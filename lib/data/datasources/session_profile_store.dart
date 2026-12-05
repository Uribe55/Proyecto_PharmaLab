import 'package:sqflite/sqflite.dart';

/// Perfil mínimo que permite reabrir el módulo del repartidor sin conexión.
///
/// No contiene contraseñas, tokens de Auth, deudas ni datos de farmacia. Solo
/// conserva la identidad ya visible y el vínculo necesario para consultar las
/// entregas cacheadas. Nunca autoriza escrituras: el backend y las reglas
/// siguen validando cada operación.
class SessionProfile {
  const SessionProfile({
    required this.uid,
    required this.role,
    required this.name,
    required this.email,
    required this.phone,
    required this.employeeId,
    required this.validatedAt,
  });

  final String uid;
  final String role;
  final String name;
  final String email;
  final String phone;
  final String employeeId;
  final DateTime validatedAt;

  bool get isDriver => role == 'repartidor';

  /// Vigencia aprobada: 72 horas desde la última validación con el servidor.
  static const Duration maxAge = Duration(hours: 72);

  bool isValidAt(DateTime now) {
    if (!isDriver || employeeId.trim().isEmpty) return false;
    final age = now.difference(validatedAt);
    return !age.isNegative && age <= maxAge;
  }
}

abstract interface class SessionProfileStore {
  Future<SessionProfile?> read(String uid);
  Future<void> save(SessionProfile profile);
  Future<void> delete(String uid);
}

class SqliteSessionProfileStore implements SessionProfileStore {
  SqliteSessionProfileStore({
    DatabaseFactory? factory,
    String? path,
    bool singleInstance = true,
  }) : this._(factory, path, singleInstance);

  SqliteSessionProfileStore._(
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
    final path = _path ?? '${await getDatabasesPath()}/pharmalab_session.db';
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

  /// Crea la tabla del perfil local. Público para reutilizarlo en pruebas.
  static Future<void> createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE session_profiles (
        uid TEXT PRIMARY KEY,
        role TEXT NOT NULL,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        phone TEXT NOT NULL,
        employee_id TEXT NOT NULL,
        validated_at INTEGER NOT NULL
      )
    ''');
  }

  @override
  Future<SessionProfile?> read(String uid) async {
    final rows = await (await _database).query(
      'session_profiles',
      where: 'uid = ?',
      whereArgs: [uid],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _fromRow(rows.single);
  }

  @override
  Future<void> save(SessionProfile profile) async {
    await (await _database).insert(
      'session_profiles',
      _toRow(profile),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> delete(String uid) async {
    await (await _database).delete(
      'session_profiles',
      where: 'uid = ?',
      whereArgs: [uid],
    );
  }

  static Map<String, Object?> _toRow(SessionProfile profile) => {
    'uid': profile.uid,
    'role': profile.role,
    'name': profile.name,
    'email': profile.email,
    'phone': profile.phone,
    'employee_id': profile.employeeId,
    'validated_at': profile.validatedAt.millisecondsSinceEpoch,
  };

  static SessionProfile _fromRow(Map<String, Object?> row) => SessionProfile(
    uid: row['uid'] as String,
    role: row['role'] as String,
    name: row['name'] as String,
    email: row['email'] as String,
    phone: row['phone'] as String,
    employeeId: row['employee_id'] as String,
    validatedAt: DateTime.fromMillisecondsSinceEpoch(
      (row['validated_at'] as num).toInt(),
    ),
  );
}
