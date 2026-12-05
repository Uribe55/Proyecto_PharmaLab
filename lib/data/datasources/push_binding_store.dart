import 'package:sqflite/sqflite.dart';

/// Guarda qué UID está vinculado a esta instalación FCM.
///
/// El manejador de mensajes en segundo plano se ejecuta en otro isolate, por
/// lo que no puede consultar el estado en memoria de la aplicación. Antes de
/// mostrar cualquier aviso lee este valor y lo compara con el UID destinatario:
/// así una instalación que cambió de cuenta o cerró sesión sin red no expone
/// información de la cuenta anterior.
class PushBindingStore {
  PushBindingStore({
    DatabaseFactory? factory,
    String? path,
    bool singleInstance = true,
  }) : this._(factory, path, singleInstance);

  PushBindingStore._(this._factory, this._path, this._singleInstance);

  final DatabaseFactory? _factory;
  final String? _path;
  final bool _singleInstance;
  Future<Database>? _opening;

  Future<Database> get _database => _opening ??= _open();

  Future<Database> _open() async {
    final factory = _factory ?? databaseFactory;
    final path = _path ?? '${await getDatabasesPath()}/pharmalab_push.db';
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: _singleInstance,
        onCreate: (db, _) => createSchema(db),
      ),
    );
  }

  /// Crea la tabla única de vinculación. Público para reutilizarlo en pruebas.
  static Future<void> createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE push_binding (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        uid TEXT,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  /// Devuelve el UID vinculado o `null` si no hay sesión registrada.
  Future<String?> read() async {
    final rows = await (await _database).query(
      'push_binding',
      where: 'id = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final value = rows.first['uid'] as String?;
    return value == null || value.trim().isEmpty ? null : value;
  }

  /// Registra el UID activo. Con `null` elimina el vínculo (cierre de sesión).
  Future<void> save(String? uid) async {
    final db = await _database;
    if (uid == null || uid.trim().isEmpty) {
      await db.delete('push_binding', where: 'id = 1');
      return;
    }
    await db.insert(
      'push_binding',
      {
        'id': 1,
        'uid': uid,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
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
}
