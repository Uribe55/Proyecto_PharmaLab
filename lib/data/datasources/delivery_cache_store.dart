import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sqflite/sqflite.dart';

import '../repositories/logistics_repository.dart';

/// Caché durable de entregas por UID.
///
/// Firestore ya mantiene su propia caché, pero no garantiza que el primer
/// snapshot llegue sin red. Esta tabla permite abrir el módulo del repartidor
/// con las entregas de la última sesión validada, sin mezclar cuentas.
abstract interface class DeliveryCache {
  Future<List<DeliveryRecord>> read(String uid);
  Future<void> replaceAll(String uid, List<DeliveryRecord> records);
  Future<void> clear(String uid);
}

class SqliteDeliveryCache implements DeliveryCache {
  SqliteDeliveryCache({
    DatabaseFactory? factory,
    String? path,
    bool singleInstance = true,
  }) : this._(factory, path, singleInstance);

  SqliteDeliveryCache._(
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
    final path = _path ?? '${await getDatabasesPath()}/pharmalab_deliveries.db';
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

  /// Crea la tabla de entregas cacheadas. Público para reutilizarlo en pruebas.
  static Future<void> createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE cached_deliveries (
        uid TEXT NOT NULL,
        delivery_id TEXT NOT NULL,
        payload TEXT NOT NULL,
        updated_at INTEGER NOT NULL,
        PRIMARY KEY (uid, delivery_id)
      )
    ''');
    await db.execute(
      'CREATE INDEX cached_deliveries_uid ON cached_deliveries(uid)',
    );
  }

  @override
  Future<List<DeliveryRecord>> read(String uid) async {
    final rows = await (await _database).query(
      'cached_deliveries',
      where: 'uid = ?',
      whereArgs: [uid],
    );
    final records = <DeliveryRecord>[];
    for (final row in rows) {
      try {
        final decoded = jsonDecode(row['payload'] as String);
        if (decoded is! Map) continue;
        final data = Map<String, dynamic>.from(decoded);
        data['from_cache'] = true;
        records.add(DeliveryRecord(row['delivery_id'] as String, data));
      } catch (_) {
        // Una fila corrupta no debe impedir mostrar el resto.
      }
    }
    return records;
  }

  @override
  Future<void> replaceAll(String uid, List<DeliveryRecord> records) async {
    final database = await _database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await database.transaction((tx) async {
      await tx.delete(
        'cached_deliveries',
        where: 'uid = ?',
        whereArgs: [uid],
      );
      for (final record in records) {
        await tx.insert('cached_deliveries', {
          'uid': uid,
          'delivery_id': record.id,
          'payload': jsonEncode(_jsonSafe(record.data)),
          'updated_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  @override
  Future<void> clear(String uid) async {
    await (await _database).delete(
      'cached_deliveries',
      where: 'uid = ?',
      whereArgs: [uid],
    );
  }

  static Object? _jsonSafe(Object? value) {
    if (value is Timestamp) return value.toDate().toIso8601String();
    if (value is DateTime) return value.toIso8601String();
    if (value is List) return [for (final item in value) _jsonSafe(item)];
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString(): _jsonSafe(entry.value),
      };
    }
    return value;
  }
}
