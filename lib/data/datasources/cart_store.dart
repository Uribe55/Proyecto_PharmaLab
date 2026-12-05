import 'dart:convert';

import 'package:sqflite/sqflite.dart';

/// Guarda el carrito por UID para sobrevivir al cierre del proceso.
///
/// No guarda credenciales ni tokens. Cada UID tiene su propia fila, de modo
/// que dos farmacias nunca comparten líneas.
abstract interface class CartStore {
  Future<List<Map<String, dynamic>>> read(String uid);
  Future<void> write(String uid, List<Map<String, dynamic>> items);
}

class SqliteCartStore implements CartStore {
  SqliteCartStore({this.open});

  final Future<Database> Function()? open;
  Future<Database>? _opening;

  Future<Database> get _database => _opening ??= (open ?? _defaultOpen)();

  Future<Database> _defaultOpen() async => openDatabase(
    '${await getDatabasesPath()}/pharmalab_cart.db',
    version: 1,
    onConfigure: (db) async {
      await db.execute('PRAGMA synchronous = FULL');
    },
    onCreate: (db, _) async {
      await db.execute(
        'CREATE TABLE cart (uid TEXT PRIMARY KEY, items TEXT NOT NULL)',
      );
    },
  );

  @override
  Future<List<Map<String, dynamic>>> read(String uid) async {
    final rows = await (await _database).query(
      'cart',
      columns: ['items'],
      where: 'uid = ?',
      whereArgs: [uid],
      limit: 1,
    );
    if (rows.isEmpty) return const [];
    final raw = rows.single['items'] as String?;
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return [
      for (final item in decoded)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  @override
  Future<void> write(String uid, List<Map<String, dynamic>> items) async {
    final db = await _database;
    await db.transaction((tx) async {
      if (items.isEmpty) {
        await tx.delete('cart', where: 'uid = ?', whereArgs: [uid]);
        return;
      }
      await tx.insert('cart', {
        'uid': uid,
        'items': jsonEncode(items),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }
}
