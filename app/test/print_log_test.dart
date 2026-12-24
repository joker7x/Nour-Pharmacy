import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/print_log.dart';

void main() {
  test('the log keeps the last twenty prints, newest first', () async {
    final store = MemoryPharmacyStore();
    final log = PrintLog(store);
    for (var i = 0; i < 25; i++) {
      await log.add(PrintEntry(
        at: DateTime(2026, 12, 22, 3, i),
        device: 'XP-233B',
        kind: 'label',
        ok: i.isEven,
        message: i.isEven ? '1 ليبل على صفحة' : 'الطابعة ماردتش',
      ));
    }
    final entries = await log.read();
    expect(entries, hasLength(PrintLog.keep));
    expect(entries.first.at.minute, 24, reason: 'newest first');
    expect(entries.first.ok, isTrue);
    expect(entries[1].message, 'الطابعة ماردتش');

    // It survives being read again from the settings row it is kept in.
    final again = await PrintLog(store).read();
    expect(again, hasLength(PrintLog.keep));
    expect(again.first.device, 'XP-233B');
  });
}
