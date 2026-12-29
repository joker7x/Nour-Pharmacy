import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// The shop's own server, on his Cloudflare account. Nothing secret lives in
/// the app: the shop code is typed once on the phone, and the device token it
/// answers with is stored on that phone only.
class SyncClient {
  SyncClient({this.baseUrl = defaultBaseUrl, http.Client? client})
      : _client = client ?? http.Client();

  // The shop's worker, reached through its own hostname. workers.dev stays as
  // the address of the worker itself; this name is what the phones talk to,
  // because a carrier that drops one can leave the other alone.
  static const String defaultBaseUrl = 'https://nour-api.pages.dev';

  final String baseUrl;
  final http.Client _client;

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'content-type': 'application/json; charset=utf-8',
      if (token != null) 'authorization': 'Bearer $token',
    };
    final encoded = body == null ? null : jsonEncode(body);
    // Nothing a network can throw reaches a screen as it is: a pharmacist
    // reads a sentence, and the technical detail stays in the log.
    http.Response response;
    try {
      response = method == 'GET'
          ? await _client.get(uri, headers: headers).timeout(timeout)
          : await _client
              .post(uri, headers: headers, body: encoded)
              .timeout(timeout);
    } on TimeoutException {
      throw SyncException(offlineMessage, 0);
    } on SocketException {
      throw SyncException(offlineMessage, 0);
    } on http.ClientException {
      throw SyncException(offlineMessage, 0);
    } on HandshakeException {
      throw SyncException(offlineMessage, 0);
    }
    final text = utf8.decode(response.bodyBytes);
    final decoded = text.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(text) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw SyncException(
          decoded['error']?.toString() ?? 'http ${response.statusCode}',
          response.statusCode);
    }
    return decoded;
  }

  Future<Map<String, dynamic>> health() => _send('GET', '/health');

  /// The first phone to run the app sets the code for the shop.
  Future<bool> claim(String code) async {
    final result = await _send('POST', '/v1/claim', body: {'code': code});
    return result['ok'] == true;
  }

  Future<({String deviceId, String token})> enroll({
    required String code,
    required String deviceId,
    required String name,
  }) async {
    final result = await _send('POST', '/v1/enroll',
        body: {'code': code, 'deviceId': deviceId, 'name': name});
    return (
      deviceId: result['deviceId'] as String,
      token: result['token'] as String,
    );
  }

  /// A shop is created once, by the number and the password he chooses.
  Future<({String shopId, String phone, String deviceId, String token})>
      signUp({
    required String phone,
    required String password,
    required String deviceId,
    required String name,
  }) async {
    final result = await _send('POST', '/v1/signup', body: {
      'phone': phone,
      'password': password,
      'deviceId': deviceId,
      'deviceName': name,
    });
    return (
      shopId: result['shopId'] as String,
      phone: result['phone'] as String,
      deviceId: result['deviceId'] as String,
      token: result['token'] as String,
    );
  }

  /// The same two things open the same shop on any phone, and every phone gets
  /// its own token.
  Future<({String shopId, String phone, String deviceId, String token})> signIn({
    required String phone,
    required String password,
    required String deviceId,
    required String name,
  }) async {
    final result = await _send('POST', '/v1/login', body: {
      'phone': phone,
      'password': password,
      'deviceId': deviceId,
      'deviceName': name,
    });
    return (
      shopId: result['shopId'] as String,
      phone: result['phone'] as String,
      deviceId: result['deviceId'] as String,
      token: result['token'] as String,
    );
  }

  /// One phone is cut off, deliberately, and the other stays signed in.
  Future<void> signOut(String token) =>
      _send('POST', '/v1/logout', body: const {}, token: token);

  Future<Map<String, dynamic>> me(String token) =>
      _send('GET', '/v1/me', token: token);

  /// The request code he sends in the Instinct chat, so the shop's own Instinct
  /// can mint the one-time code he types.
  Future<({String requestCode, int minutes})> resetRequest(String phone) async {
    final result =
        await _send('POST', '/v1/reset/request', body: {'phone': phone});
    return (
      requestCode: result['requestCode'] as String,
      minutes: (result['minutes'] as num?)?.toInt() ?? 15,
    );
  }

  Future<void> resetComplete({
    required String phone,
    required String code,
    required String password,
  }) =>
      _send('POST', '/v1/reset/complete',
          body: {'phone': phone, 'code': code, 'password': password});

  /// Pushes a batch. An op the server already has comes back in `duplicates`
  /// instead of being counted again.
  Future<({List<String> accepted, List<String> duplicates})> push(
    String token,
    List<Map<String, dynamic>> ops,
  ) async {
    final result =
        await _send('POST', '/v1/ops', body: {'ops': ops}, token: token);
    return (
      accepted: (result['accepted'] as List? ?? const []).cast<String>(),
      duplicates: (result['duplicates'] as List? ?? const []).cast<String>(),
    );
  }

  Future<({int version, int count, List<Map<String, dynamic>> items})> catalog(
    String token, {
    int since = 0,
  }) async {
    final result = await _send('GET', '/v1/catalog?since=$since', token: token);
    return (
      version: (result['version'] as num?)?.toInt() ?? 0,
      count: (result['count'] as num?)?.toInt() ?? 0,
      items: (result['items'] as List? ?? const []).cast<Map<String, dynamic>>(),
    );
  }

  /// One page of the shop's own history, by entity, so a wiped phone can
  /// rebuild it a page at a time.
  /// One page after [after] — the last id this phone already has, not an
  /// offset. The server reads one index range instead of walking every row
  /// before the page, so page two hundred costs what page one costs.
  Future<({int total, List<Map<String, dynamic>> rows})> history(
    String token,
    String entity, {
    String after = '',
    int limit = 500,
  }) async {
    final query = Uri(queryParameters: {
      'entity': entity,
      'after': after,
      'limit': '$limit',
    }).query;
    final result = await _send('GET', '/v1/history?$query', token: token);
    return (
      total: (result['total'] as num?)?.toInt() ?? 0,
      rows:
          (result['rows'] as List? ?? const []).cast<Map<String, dynamic>>(),
    );
  }

  /// The whole shop as it leaves the server, read as it arrives instead of
  /// held in memory first: the caller writes the bytes straight to a file, so
  /// a shop of fifty thousand tickets never sits in the heap.
  Future<http.StreamedResponse> stream(String token, String path,
      {Duration timeout = const Duration(minutes: 5)}) async {
    final request = http.Request('GET', Uri.parse('$baseUrl$path'))
      ..headers['authorization'] = 'Bearer $token';
    try {
      return await _client.send(request).timeout(timeout);
    } on TimeoutException {
      throw SyncException(offlineMessage, 0);
    } on SocketException {
      throw SyncException(offlineMessage, 0);
    } on http.ClientException {
      throw SyncException(offlineMessage, 0);
    } on HandshakeException {
      throw SyncException(offlineMessage, 0);
    }
  }

  /// What this launch cost, sent so nobody has to ask him for a log. Fire and
  /// forget: a failure here is nothing.
  Future<void> sendDiag(String token, Map<String, dynamic> body) async {
    await _send('POST', '/v1/diag', token: token, body: body);
  }

  Future<Map<String, dynamic>> summary(String token) =>
      _send('GET', '/v1/summary', token: token);
}

/// What a screen says when the line is down. The host name, the socket error
/// and the URI never appear in front of a pharmacist.
const String offlineMessage = 'مش عارفين نوصل بالسيرفر دلوقتي — اتأكد من النت وجرب تاني';

class SyncException implements Exception {
  SyncException(this.message, this.status);
  final String message;
  final int status;

  /// True when the phone should keep the queue and try again later.
  bool get retryable => status >= 500 || status == 408 || status == 429;

  @override
  String toString() => 'SyncException($status): $message';
}
