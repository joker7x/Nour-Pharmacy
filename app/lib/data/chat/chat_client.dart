import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// The chat in the app, on the shop's own worker.
///
/// One thing to know before reading further: this client never computes an
/// invoice. The lines, the matches, the totals and the difference all come
/// back from the server, computed there from the lines. A screen that added
/// up its own money would be a second opinion, and two opinions about a total
/// is how a shop ends up with two answers.
class ChatClient {
  ChatClient({
    this.baseUrl = defaultBaseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
  }) : _client = client ?? http.Client();

  static const String defaultBaseUrl = 'https://nour-api.pages.dev';

  final String baseUrl;
  final http.Client _client;
  final Duration timeout;

  static const String offline = 'مفيش نت دلوقتي. جرّب تاني لما الشبكة ترجع.';

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    required String token,
    Map<String, dynamic>? body,
    Duration? wait,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'content-type': 'application/json; charset=utf-8',
      'authorization': 'Bearer $token',
    };
    http.Response response;
    try {
      response = method == 'GET'
          ? await _client.get(uri, headers: headers).timeout(wait ?? timeout)
          : await _client
              .post(uri, headers: headers, body: jsonEncode(body ?? const {}))
              .timeout(wait ?? timeout);
    } on TimeoutException {
      throw const ChatException('السيرفر خد وقت أطول من اللازم. جرّب تاني.');
    } on SocketException {
      throw const ChatException(offline);
    } on HandshakeException {
      throw const ChatException(offline);
    } on http.ClientException {
      throw const ChatException('الاتصال بالسيرفر اتقطع قبل ما يرد. جرّب تاني.');
    }
    final text = utf8.decode(response.bodyBytes);
    Map<String, dynamic> answer;
    try {
      answer = text.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(text) as Map<String, dynamic>;
    } catch (_) {
      throw const ChatException('رد السيرفر مش مفهوم. جرّب تاني.');
    }
    if (response.statusCode >= 400) {
      throw ChatException(_messageFor(answer['error']?.toString()),
          status: response.statusCode);
    }
    return answer;
  }

  static String _messageFor(String? error) => switch (error) {
        'unauthorized' => 'الجهاز مش مربوط بالحساب. سجّل الدخول تاني.',
        'too_big' => 'الصورة كبيرة أوي. جرّب صورة أصغر.',
        'one_input' => 'ابعت حاجة واحدة بس.',
        'no_draft' => 'مفيش فاتورة مفتوحة في الشات ده.',
        'too_many' => 'استخدمت الشات كتير في الساعة دي. جرّب بعد شوية.',
        _ => 'حصلت مشكلة. جرّب تاني.',
      };

  /// The thread as it stands. [after] is the last sequence the screen holds,
  /// so a poll only pays for what is new.
  Future<ChatThread> thread(String token,
      {String? threadId, int after = 0}) async {
    final query = Uri(queryParameters: {
      if (threadId != null && threadId.isNotEmpty) 'threadId': threadId,
      if (after > 0) 'after': '$after',
    }).query;
    final answer =
        await _send('GET', '/v1/chat/thread${query.isEmpty ? '' : '?$query'}',
            token: token);
    return ChatThread.fromJson(answer);
  }

  /// A photo or the words of a message. Returns the moment the message is
  /// stored: the email to the shop's Instinct goes out behind it, and the
  /// answer arrives on the thread.
  Future<({String threadId, String messageId, int seq})> sendText(
      String token, String text,
      {String? threadId}) async {
    final answer = await _send('POST', '/v1/chat/send', token: token, body: {
      'text': text,
      if (threadId != null) 'threadId': threadId,
    });
    return (
      threadId: answer['threadId'] as String,
      messageId: answer['messageId'] as String,
      seq: (answer['seq'] as num?)?.toInt() ?? 0,
    );
  }

  Future<({String threadId, String messageId, int seq})> sendPhoto(
    String token, {
    required String image,
    String mime = 'image/jpeg',
    String? threadId,
  }) async {
    final answer = await _send('POST', '/v1/chat/send',
        token: token,
        body: {
          'image': image,
          'mime': mime,
          if (threadId != null) 'threadId': threadId,
        },
        // A photograph over a slow line is the one call worth waiting on.
        wait: const Duration(seconds: 60));
    return (
      threadId: answer['threadId'] as String,
      messageId: answer['messageId'] as String,
      seq: (answer['seq'] as num?)?.toInt() ?? 0,
    );
  }

  /// A line he settled himself, from the shortlist the server showed him. No
  /// email, no waiting: the same second.
  Future<void> pick(String token, {required String threadId, required int lineNo, required String itemId}) =>
      _send('POST', '/v1/chat/send', token: token, body: {
        'threadId': threadId,
        'pick': {'lineNo': lineNo, 'itemId': itemId},
      });

  Future<void> act(String token, {required String threadId, required String action}) =>
      _send('POST', '/v1/chat/send', token: token, body: {
        'threadId': threadId,
        'action': action,
      });
}

class ChatException implements Exception {
  const ChatException(this.message, {this.status = 0});
  final String message;
  final int status;
  @override
  String toString() => 'ChatException($status): $message';
}

class ChatThread {
  const ChatThread({
    required this.threadId,
    required this.messages,
    required this.pending,
    this.draft,
  });

  final String threadId;
  final List<ChatMessage> messages;
  final bool pending;
  final ChatDraft? draft;

  factory ChatThread.fromJson(Map<String, dynamic> json) {
    final rows = (json['messages'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ChatMessage.fromJson)
        .toList(growable: false);
    return ChatThread(
      threadId: json['threadId']?.toString() ?? '',
      messages: rows,
      pending: json['pending'] == true,
      draft: json['draft'] is Map<String, dynamic>
          ? ChatDraft.fromJson(json['draft'] as Map<String, dynamic>)
          : null,
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.seq,
    required this.role,
    required this.kind,
    required this.text,
    required this.status,
    required this.at,
    this.data,
  });

  final String id;
  final int seq;
  final String role; // user | assistant
  final String kind; // text | photo | card | note
  final String text;
  final String status; // sending | queued | delivered | failed | answered | sent
  final DateTime at;
  final Map<String, dynamic>? data;

  bool get isUser => role == 'user';
  String? get card => data?['card']?.toString();

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id']?.toString() ?? '',
        seq: (json['seq'] as num?)?.toInt() ?? 0,
        role: json['role']?.toString() ?? 'assistant',
        kind: json['kind']?.toString() ?? 'text',
        text: json['text']?.toString() ?? '',
        status: json['status']?.toString() ?? 'sent',
        at: DateTime.tryParse(json['at']?.toString() ?? '')?.toLocal() ??
            DateTime.now(),
        data: json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : null,
      );
}

class ChatDraft {
  const ChatDraft({
    required this.lines,
    required this.matched,
    required this.choice,
    required this.missing,
    required this.total,
    required this.saved,
    this.supplier = '',
    this.number = '',
  });

  final int lines;
  final int matched;
  final int choice;
  final int missing;
  final double total;
  final bool saved;
  final String supplier;
  final String number;

  factory ChatDraft.fromJson(Map<String, dynamic> json) => ChatDraft(
        lines: (json['lines'] as num?)?.toInt() ?? 0,
        matched: (json['matched'] as num?)?.toInt() ?? 0,
        choice: (json['choice'] as num?)?.toInt() ?? 0,
        missing: (json['missing'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num?)?.toDouble() ?? 0,
        saved: json['saved'] == true,
        supplier: json['supplier']?.toString() ?? '',
        number: json['number']?.toString() ?? '',
      );
}
