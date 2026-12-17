/// The tables the sync engine pushes, named as the desktop `SyncOutboxEntry`
/// names them so both apps can drain one queue.
enum SyncEntity { item, ticket, purchase, vendor, shift, cashMovement }

enum SyncAction { upsert, delete }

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
