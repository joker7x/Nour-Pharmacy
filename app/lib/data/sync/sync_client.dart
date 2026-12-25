import 'dart:convert';

import 'package:http/http.dart' as http;

/// The shop's own server, on his Cloudflare account. Nothing secret lives in
/// the app: the shop code is typed once on the phone, and the device token it
/// answers with is stored on that phone only.
class SyncClient {
  SyncClient({this.baseUrl = defaultBaseUrl, http.Client? client})
      : _client = client ?? http.Client();

  static const String defaultBaseUrl =
      'https://nour-pharmacy-api.wagihm62.workers.dev';

  final String baseUrl;
  final http.Client _client;

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'content-type': 'application/json; charset=utf-8',
      if (token != null) 'authorization': 'Bearer $token',
    };
    final encoded = body == null ? null : jsonEncode(body);
    final response = method == 'GET'
        ? await _client.get(uri, headers: headers).timeout(timeout)
        : await _client
            .post(uri, headers: headers, body: encoded)
            .timeout(timeout);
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

  Future<Map<String, dynamic>> summary(String token) =>
      _send('GET', '/v1/summary', token: token);
}

class SyncException implements Exception {
  SyncException(this.message, this.status);
  final String message;
  final int status;

  /// True when the phone should keep the queue and try again later.
  bool get retryable => status >= 500 || status == 408 || status == 429;

  @override
  String toString() => 'SyncException($status): $message';
}
