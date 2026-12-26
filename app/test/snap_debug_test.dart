import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('what a dart client is served', () async {
    final token = File('/tmp/measure_token.txt').readAsStringSync().trim();
    final client = HttpClient()..autoUncompress = false;
    final request =
        await client.getUrl(Uri.parse('https://nour-api.pages.dev/v1/snapshot'));
    request.headers.set('authorization', 'Bearer $token');
    final response = await request.close();
    print('status=${response.statusCode} '
        'encoding=${response.headers.value('content-encoding')} '
        'type=${response.headers.value('content-type')}');
    var wire = 0;
    await for (final chunk in response) {
      wire += chunk.length;
    }
    print('wire bytes=$wire');
    client.close(force: true);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
