import 'package:sqflite/sqflite.dart';

/// Acción de entrega guardada en el teléfono antes de intentar el envío.
class PendingActionRecord {
  const PendingActionRecord({
    required this.id,
    required this.uid,
    required this.orderNumber,
    required this.action,
    required this.createdAt,
    this.deliveryId,
    this.remoteState,
    this.schemaVersion,
    this.attemptId,
    this.reason = '',
    this.note = '',
    this.attempts = 0,
    this.lastError,
    this.conflict,
  });

  final String id;
  final String uid;
  final String orderNumber;
  final String action;
  final DateTime createdAt;
  final String? deliveryId;
  final String? remoteState;
  final String? schemaVersion;
  final String? attemptId;
  final String reason;
  final String note;
  final int attempts;
  final String? lastError;
  final String? conflict;

  PendingActionRecord copyWith({int? attempts, String? lastError, String? conflict}) =>
      PendingActionRecord(
        id: id,
        uid: uid,
        orderNumber: orderNumber,
        action: action,
        createdAt: createdAt,
        deliveryId: deliveryId,
        remoteState: remoteState,
        schemaVersion: schemaVersion,
        attemptId: attemptId,
        reason: reason,
        note: note,
        attempts: attempts ?? this.attempts,
        lastError: lastError ?? this.lastError,
        conflict: conflict ?? this.conflict,
      );
}

abstract interface class OfflineActionStore {
  Future<List<PendingActionRecord>> read(String uid);
  Future<void> add(PendingActionRecord record);
  Future<void> update(PendingActionRecord record);
  Future<void> remove(String id);
  Future<void> removeByOrder(String uid, String orderNumber);
}

class SqliteOfflineActionStore implements OfflineActionStore {
  SqliteOfflineActionStore({this.open});

  final Future<Database> Function()? open;
  Future<Database>? _opening;

  Future<Database> get _database => _opening ??= (open ?? _defaultOpen)();

  Future<Database> _defaultOpen() async => openDatabase(
    '${await getDatabasesPath()}/pharmalab_offline.db',
    version: 2,
    onConfigure: (db) async {
      await db.execute('PRAGMA synchronous = FULL');
    },
    onCreate: (db, _) async {
      await db.execute('''
        CREATE TABLE pending_delivery_actions (
          id TEXT PRIMARY KEY,
          uid TEXT NOT NULL,
          order_number TEXT NOT NULL,
          action TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          delivery_id TEXT,
          remote_state TEXT,
          schema_version TEXT,
          attempt_id TEXT,
          reason TEXT NOT NULL,
          note TEXT NOT NULL,
          attempts INTEGER NOT NULL,
          last_error TEXT,
          conflict TEXT
        )
      ''');
      await db.execute(
        'CREATE INDEX pending_delivery_uid ON pending_delivery_actions(uid)',
      );
    },
    onUpgrade: (db, oldVersion, _) async {
      // v2: conserva el mensaje de conflicto para que siga visible tras
      // reiniciar la aplicación.
      if (oldVersion < 2) {
        await db.execute(
          'ALTER TABLE pending_delivery_actions ADD COLUMN conflict TEXT',
        );
      }
    },
  );

  @override
  Future<List<PendingActionRecord>> read(String uid) async {
    final rows = await (await _database).query(
      'pending_delivery_actions',
      where: 'uid = ?',
      whereArgs: [uid],
      orderBy: 'created_at ASC',
    );
    return [for (final row in rows) _fromRow(row)];
  }

  @override
  Future<void> add(PendingActionRecord record) async {
    await (await _database).insert(
      'pending_delivery_actions',
      _toRow(record),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> update(PendingActionRecord record) async {
    await (await _database).update(
      'pending_delivery_actions',
      _toRow(record),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  @override
  Future<void> remove(String id) async {
    await (await _database).delete(
      'pending_delivery_actions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> removeByOrder(String uid, String orderNumber) async {
    await (await _database).delete(
      'pending_delivery_actions',
      where: 'uid = ? AND order_number = ?',
      whereArgs: [uid, orderNumber],
    );
  }

  static Map<String, Object?> _toRow(PendingActionRecord record) => {
    'id': record.id,
    'uid': record.uid,
    'order_number': record.orderNumber,
    'action': record.action,
    'created_at': record.createdAt.millisecondsSinceEpoch,
    'delivery_id': record.deliveryId,
    'remote_state': record.remoteState,
    'schema_version': record.schemaVersion,
    'attempt_id': record.attemptId,
    'reason': record.reason,
    'note': record.note,
    'attempts': record.attempts,
    'last_error': record.lastError,
    'conflict': record.conflict,
  };

  static PendingActionRecord _fromRow(Map<String, Object?> row) =>
      PendingActionRecord(
        id: row['id'] as String,
        uid: row['uid'] as String,
        orderNumber: row['order_number'] as String,
        action: row['action'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (row['created_at'] as num).toInt(),
        ),
        deliveryId: row['delivery_id'] as String?,
        remoteState: row['remote_state'] as String?,
        schemaVersion: row['schema_version'] as String?,
        attemptId: row['attempt_id'] as String?,
        reason: row['reason'] as String? ?? '',
        note: row['note'] as String? ?? '',
        attempts: (row['attempts'] as num?)?.toInt() ?? 0,
        lastError: row['last_error'] as String?,
        conflict: row['conflict'] as String?,
      );
}
