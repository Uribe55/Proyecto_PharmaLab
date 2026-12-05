import 'package:sqflite/sqflite.dart';

import '../../models/app_notification.dart';
import '../../models/order.dart';

/// Historial de avisos persistido por UID.
///
/// Cada cuenta conserva únicamente sus propios mensajes. El historial no se
/// mezcla al cambiar de usuario y sobrevive al cierre de la aplicación.
abstract interface class NotificationStore {
  Future<List<AppNotification>> read(String uid);
  Future<void> write(String uid, List<AppNotification> notifications);
  Future<void> clear(String uid);
}

class SqliteNotificationStore implements NotificationStore {
  SqliteNotificationStore({
    DatabaseFactory? factory,
    String? path,
    bool singleInstance = true,
  }) : this._(factory, path, singleInstance);

  SqliteNotificationStore._(
    this._factory,
    this._path,
    this._singleInstance,
  );

  final DatabaseFactory? _factory;
  final String? _path;
  final bool _singleInstance;
  Future<Database>? _opening;

  Future<Database> get _database => _opening ??= _open();

  Future<Database> _open() async {
    final factory = _factory ?? databaseFactory;
    final path = _path ?? '${await getDatabasesPath()}/pharmalab_notifications.db';
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: _singleInstance,
        onConfigure: (db) async {
          await db.execute('PRAGMA synchronous = FULL');
        },
        onCreate: (db, _) => createSchema(db),
      ),
    );
  }

  /// Crea la tabla del historial. Público para reutilizarlo en pruebas.
  static Future<void> createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE notification_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uid TEXT NOT NULL,
        order_number TEXT NOT NULL,
        status TEXT,
        message TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        read INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX notification_history_uid ON notification_history(uid, created_at DESC)',
    );
  }

  @override
  Future<List<AppNotification>> read(String uid) async {
    final rows = await (await _database).query(
      'notification_history',
      where: 'uid = ?',
      whereArgs: [uid],
      orderBy: 'created_at DESC, id DESC',
      limit: 100,
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<void> write(String uid, List<AppNotification> notifications) async {
    final db = await _database;
    await db.transaction((tx) async {
      await tx.delete(
        'notification_history',
        where: 'uid = ?',
        whereArgs: [uid],
      );
      for (final notification in notifications.take(100)) {
        await tx.insert('notification_history', _toRow(uid, notification));
      }
    });
  }

  @override
  Future<void> clear(String uid) async {
    await (await _database).delete(
      'notification_history',
      where: 'uid = ?',
      whereArgs: [uid],
    );
  }

  /// Cierra la base para pruebas y para liberar el archivo en Windows.
  Future<void> close() async {
    final opening = _opening;
    _opening = null;
    if (opening != null) {
      final db = await opening;
      await db.close();
    }
  }

  static Map<String, Object?> _toRow(
    String uid,
    AppNotification notification,
  ) => {
    'uid': uid,
    'order_number': notification.orderNumber,
    'status': notification.status?.name,
    'message': notification.message,
    'created_at': notification.createdAt.millisecondsSinceEpoch,
    'read': notification.read ? 1 : 0,
  };

  static AppNotification _fromRow(Map<String, Object?> row) {
    final statusName = row['status'] as String?;
    OrderStatus? status;
    if (statusName != null) {
      for (final value in OrderStatus.values) {
        if (value.name == statusName) {
          status = value;
          break;
        }
      }
    }
    return AppNotification(
      id: (row['id'] as num?)?.toInt(),
      orderNumber: row['order_number'] as String? ?? '',
      status: status,
      message: row['message'] as String? ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (row['created_at'] as num).toInt(),
      ),
      read: ((row['read'] as num?)?.toInt() ?? 0) == 1,
    );
  }
}
