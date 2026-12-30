import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pharmacy_app/data/ai/ai_invoice_client.dart';
import 'package:pharma_core/pharma_core.dart';

void main() {
  test('a reading comes back as a draft he can review', () async {
    late http.Request seen;
    final client = AiInvoiceClient(
      baseUrl: 'https://example.test',
      client: MockClient((request) async {
        seen = request;
        return http.Response(
          jsonEncode({
            'ok': true,
            'supplier': 'ابن سينا',
            'vendor': {
              'status': 'matched',
              'item': {'id': 'v1', 'name': 'Ibn Sina Pharma'},
            },
            'lines': [
              {
                'name': 'أوجمنتين 1 جم',
                'packs': 10,
                'discount': 15,
                'expiry': '06-28',
                'status': 'matched',
                'item': {'id': '1', 'name': 'AUGMENTIN', 'cost': 70, 'sales': 102.35},
                'candidates': [],
              },
              {
                'name': 'سيفوتاكس',
                'packs': 3,
                'status': 'unsure',
                'item': null,
                'candidates': [],
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final reading = await client.readWords(token: 't', text: 'افتح فاتورة');
    expect(reading, isA<InvoiceRead>());
    final draft = (reading as InvoiceRead).draft;
    expect(draft.vendorName, 'Ibn Sina Pharma');
    expect(draft.total, const Money(87000), reason: 'the unsure line is not in it');
    expect(draft.canSave, isFalse);
    expect(seen.headers['authorization'], 'Bearer t');
    expect(jsonDecode(seen.body)['text'], 'افتح فاتورة');
  });

  test('an unreadable page is a failure that keeps what was heard', () async {
    final client = AiInvoiceClient(
      baseUrl: 'https://example.test',
      client: MockClient((_) async => http.Response(
            jsonEncode({'ok': false, 'error': 'unreadable', 'heard': 'اوجمنتين عشرة علب'}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          )),
    );
    final reading = await client.readVoice(token: 't', bytes: [1, 2, 3]);
    expect(reading, isA<InvoiceFailed>());
    final failed = reading as InvoiceFailed;
    expect(failed.heard, 'اوجمنتين عشرة علب');
    expect(failed.message, contains('مقدرتش أقرا'));
  });

  test('no network is a sentence, not a stack trace', () async {
    final client = AiInvoiceClient(
      baseUrl: 'https://example.test',
      client: MockClient((_) async => throw http.ClientException('down')),
    );
    final reading = await client.readPhoto(token: 't', bytes: [1]);
    expect(reading, isA<InvoiceFailed>());
    expect((reading as InvoiceFailed).message, contains('نت'));
  });
}
