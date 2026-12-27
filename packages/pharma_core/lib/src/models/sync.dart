/// The tables the sync engine pushes, named as the desktop `SyncOutboxEntry`
/// names them so both apps can drain one queue.
enum SyncEntity { item, ticket, purchase, vendor, shift, cashMovement }

enum SyncAction { upsert, delete }

/// The names the queue is written with.
///
/// They are a protocol, not a label: the desktop app drains the same queue and
/// the server switches on them (`op.n === 'item'`). So they are spelled out as
/// literal strings here instead of taken from the enum's identifier, which a
/// renamed or obfuscated build would change under the queue's feet.
String syncEntityWire(SyncEntity entity) => switch (entity) {
      SyncEntity.item => 'item',
      SyncEntity.ticket => 'ticket',
      SyncEntity.purchase => 'purchase',
      SyncEntity.vendor => 'vendor',
      SyncEntity.shift => 'shift',
      SyncEntity.cashMovement => 'cashMovement',
    };

String syncActionWire(SyncAction action) => switch (action) {
      SyncAction.upsert => 'upsert',
      SyncAction.delete => 'delete',
    };

/// Reads a name back. Null when the row carries something this build does not
/// know, so a queue written by a different build is left alone instead of being
/// pushed as the wrong table.
SyncEntity? syncEntityFromWire(String raw) => switch (raw.trim()) {
      'item' => SyncEntity.item,
      'ticket' => SyncEntity.ticket,
      'purchase' => SyncEntity.purchase,
      'vendor' => SyncEntity.vendor,
      'shift' => SyncEntity.shift,
      'cashMovement' => SyncEntity.cashMovement,
      _ => null,
    };

SyncAction? syncActionFromWire(String raw) => switch (raw.trim()) {
      'upsert' => SyncAction.upsert,
      'delete' => SyncAction.delete,
      _ => null,
    };

/// A row waiting to be pushed to Neon. Nothing is ever pushed from the UI
/// path: a sale commits locally first, then this queue drains.
class SyncOutboxEntry {
  const SyncOutboxEntry({
    required this.id,
    required this.entity,
    required this.entityId,
    required this.action,
    required this.payload,
    required this.createdAt,
    this.attempts = 0,
    this.lastError,
    this.rev = 1,
  });

  final int id;
  final SyncEntity entity;
  final String entityId;
  final SyncAction action;
  final String payload;
  final String createdAt;
  final int attempts;
  final String? lastError;
  final int rev;

  SyncOutboxEntry withAttempt(String error) => SyncOutboxEntry(
        id: id,
        entity: entity,
        entityId: entityId,
        action: action,
        payload: payload,
        createdAt: createdAt,
        attempts: attempts + 1,
        lastError: error,
        rev: rev,
      );

  String get key => '${entity.name}:$entityId';
}
