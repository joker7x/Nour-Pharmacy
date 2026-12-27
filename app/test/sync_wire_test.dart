import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';

void main() {
  test('the queue is written with names the server and the desktop know', () {
    expect(syncEntityWire(SyncEntity.item), 'item');
    expect(syncEntityWire(SyncEntity.cashMovement), 'cashMovement');
    expect(syncActionWire(SyncAction.upsert), 'upsert');
    expect(syncActionWire(SyncAction.delete), 'delete');
  });

  test('a name written by an older build still reads', () {
    expect(syncEntityFromWire('ticket'), SyncEntity.ticket);
    expect(syncEntityFromWire('purchase'), SyncEntity.purchase);
    expect(syncActionFromWire('delete'), SyncAction.delete);
  });

  test('a name this build cannot read is reported, not guessed', () {
    // What an obfuscated release writes: its own renamed identifiers.
    expect(syncEntityFromWire('aX'), isNull);
    expect(syncActionFromWire('bY'), isNull);
  });
}
