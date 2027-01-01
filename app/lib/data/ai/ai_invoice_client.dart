import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:pharma_core/pharma_core.dart';

/// What came back from reading an invoice: either the draft he reviews, or the
/// reason there is no draft. A failure never carries made-up lines.
sealed class InvoiceReading {
  const InvoiceReading({this.heard = ''});

  /// What the voice note was heard as, when there was one. Shown with a
  /// failure so he can see what the phone thought he said.
  final String heard;
}

class InvoiceRead extends InvoiceReading {
  const InvoiceRead(this.draft, {super.heard});

  final InvoiceDraft draft;
}

class InvoiceFailed extends InvoiceReading {
  const InvoiceFailed(this.message, {super.heard});

  final String message;
}

/// Sends a photo, a voice note, or the words of one to the shop's own worker
/// and comes back with the lines it read.
///
/// Nothing here saves anything: the worker writes nothing, and the save is the
/// review screen's button.
class AiInvoiceClient {
  AiInvoiceClient({
    this.baseUrl = defaultBaseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 90),
  }) : _client = client ?? http.Client();

  static const String defaultBaseUrl = 'https://nour-api.pages.dev';

  /// Reading a page takes longer than a normal call, and a pharmacist waiting
  /// on a spinner deserves an answer either way.
  final Duration timeout;
  final String baseUrl;
  final http.Client _client;

  static const String _offline = 'مفيش نت دلوقتي. جرّب تاني لما الشبكة ترجع.';

  /// [fields] is what he asked the reader to read: `packs`, `discount`,
  /// `expiry`. Empty means all three — a field he turned off is never read.
  /// [names] is the name column cut out and enlarged, when the phone could
  /// make it. The reader names the lines from that one and keeps the numbers
  /// from the whole page.
  Future<InvoiceReading> readPhoto({
    required String token,
    required List<int> bytes,
    String mime = 'image/jpeg',
    List<String> fields = const [],
    List<int>? names,
  }) =>
      _send(token, {
        'image': base64Encode(bytes),
        'mime': mime,
        if (names != null && names.isNotEmpty) 'names': base64Encode(names),
        if (fields.isNotEmpty) 'fields': fields,
      });

  Future<InvoiceReading> readVoice({
    required String token,
    required List<int> bytes,
  }) =>
      _send(token, {'audio': base64Encode(bytes)});

  Future<InvoiceReading> readWords({
    required String token,
    required String text,
    List<String> fields = const [],
  }) =>
      _send(token, {'text': text, if (fields.isNotEmpty) 'fields': fields});

  Future<InvoiceReading> _send(String token, Map<String, dynamic> body) async {
    final uri = Uri.parse('$baseUrl/v1/ai/invoice');
    http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'content-type': 'application/json; charset=utf-8',
              'authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(timeout);
    } on TimeoutException {
      return const InvoiceFailed('السيرفر خد وقت أطول من اللازم. جرّب تاني.');
    } on SocketException {
      return const InvoiceFailed(_offline);
    } on HandshakeException {
      return const InvoiceFailed(_offline);
    } on http.ClientException {
      // The line dropped mid-request. It is not «مفيش نت»: the phone had a
      // network and the request was on its way.
      return const InvoiceFailed('الاتصال بالسيرفر اتقطع قبل ما يرد. جرّب تاني.');
    }

    Map<String, dynamic> answer;
    try {
      final text = utf8.decode(response.bodyBytes);
      answer = text.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(text) as Map<String, dynamic>;
    } catch (_) {
      return const InvoiceFailed('رد السيرفر مش مفهوم. جرّب تاني.');
    }

    final heard = answer['heard']?.toString() ?? '';
    if (response.statusCode >= 500) {
      // The server gave up or ran out of time: telling him his network is down
      // sends him looking in the wrong place.
      return InvoiceFailed(
          'السيرفر خد وقت أطول من اللازم (${response.statusCode}). جرّب تاني بعد لحظات.',
          heard: heard);
    }
    if (response.statusCode >= 400) {
      return InvoiceFailed(_messageFor(answer['error']?.toString()), heard: heard);
    }
    if (answer['ok'] != true) {
      // The model answered with something that is not a reading. He sees what
      // was heard, and nothing is invented on his behalf.
      return InvoiceFailed(_messageFor(answer['error']?.toString()), heard: heard);
    }
    return InvoiceRead(InvoiceDraft.fromReading(answer), heard: heard);
  }

  static String _messageFor(String? error) => switch (error) {
        'unreadable' => 'مقدرتش أقرا الفاتورة. صوّرها أوضح أو اكتب السطر بنفسك.',
        'too_big' => 'الملف كبير أوي. صوّر الفاتورة على جزئين.',
        'too_many' => 'استخدمت القراءة كتير في الساعة دي. جرّب بعد شوية.',
        'ai_unavailable' => 'القراءة مش متاحة دلوقتي على السيرفر.',
        'one_input' => 'ابعت حاجة واحدة بس: صورة أو فويس أو كلام.',
        'model_failed' => 'حصلت مشكلة في القراءة. جرّب تاني.',
        'unauthorized' => 'الجهاز مش مربوط بالحساب. سجّل الدخول تاني.',
        _ => 'مقدرتش أقرا الفاتورة دلوقتي. جرّب تاني.',
      };
}
