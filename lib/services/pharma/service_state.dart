part of '../pharma_service.dart';

/// Estado y conversiones compartidos por los módulos del servicio.
abstract class _PharmaServiceState extends ChangeNotifier {
  final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  // Regla de unicidad: el NIT se registra como identificador de reserva.
  final RegExp _nitPattern = RegExp(r'^[0-9]{7,15}$');

  final List<Product> _products = [];
  final List<PharmacyOrder> _orders = [];
  final Map<String, _Account> _accounts = {};

  AppUser? _currentUser;
  PharmacyProfile? _currentPharmacy;
  String? _uid;
  bool _passwordChangeRequired = false;
  bool get passwordChangeRequired => _passwordChangeRequired;
  String? _pharmacyId;
  String? _employeeId;
  Future<void>? _pendingLogout;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _commercialSubscription;
  int _commercialGeneration = 0;
  SessionProfileStore? _profileStore;
  bool _offlineSession = false;
  bool _sessionVerified = false;

  /// Perfil local mínimo para reabrir el módulo del repartidor sin red.
  ///
  /// Solo se adjunta en los puntos de entrada reales; las pruebas de widgets
  /// sin Firebase no tocan SQLite.
  void attachProfileStore(SessionProfileStore store) {
    _profileStore = store;
  }

  // ---------------------------------------------------------------- Sesión

  AppUser? get currentUser => _currentUser;

  UserRole get role => _currentUser?.role ?? UserRole.cliente;

  PharmacyProfile get pharmacy =>
      _currentPharmacy ??
      (usesFirebase
          ? const PharmacyProfile(
              commercialName: 'Farmacia no disponible',
              nit: '',
              responsible: '',
              phone: '',
              address: '',
              email: '',
            )
          : PharmaService.demoProfile);

  bool get isLoggedIn => _currentUser != null;

  String? get uid => _uid;

  String? get pharmacyId => _pharmacyId;

  /// Empleado activo asociado al UID, cuando corresponde.
  String? get employeeId => _employeeId;

  /// `true` cuando la sesión se abrió con el perfil local por falta de red.
  bool get isOfflineSession => _offlineSession;

  /// `true` cuando la última validación contra el servidor fue exitosa.
  bool get sessionVerified => _sessionVerified;

  /// La sincronización y las escrituras remotas deben esperar revalidación.
  bool get needsRevalidation => _offlineSession || !_sessionVerified;

  /// `true` cuando la app se inicializó con Firebase y puede autenticar y
  /// consultar Firestore. Las pruebas de widgets trabajan en modo local.
  bool get usesFirebase {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  FirebaseAuth get _auth => FirebaseEnvironment.auth;
  FirebaseFirestore get _db => FirebaseEnvironment.firestore;

  void _resetDemoData() {
    _products
      ..clear()
      ..addAll(buildSeedProducts());
    _orders
      ..clear()
      ..addAll(buildSeedOrders(PharmaService.demoProfile));
  }

  void _clearSession() {
    _commercialGeneration++;
    unawaited(_commercialSubscription?.cancel());
    _commercialSubscription = null;
    _passwordChangeRequired = false;
    _currentUser = null;
    _currentPharmacy = null;
    _uid = null;
    _pharmacyId = null;
    _employeeId = null;
    _offlineSession = false;
    _sessionVerified = false;
  }

  /// Solo banderas comerciales: no restaura sesiones ni persiste carritos.
  void _watchClientCommercialStatus() {
    if (!usesFirebase ||
        _currentUser?.role != UserRole.cliente ||
        _uid == null) {
      return;
    }
    final uid = _uid!, generation = ++_commercialGeneration;
    unawaited(_commercialSubscription?.cancel());
    _commercialSubscription = _db
        .doc('usuarios/$uid')
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snapshot) {
            if (generation != _commercialGeneration ||
                _uid != uid ||
                snapshot.metadata.isFromCache ||
                snapshot.metadata.hasPendingWrites) {
              return;
            }
            final data = snapshot.data(), current = _currentUser;
            if (data == null || current == null) return;
            // Los nuevos cambios auditados garantizan igualdad con la farmacia.
            // Para documentos heredados conservar la deuda combinada al iniciar sesión.
            final debt = data['ultimo_cambio_comercial'] is Map
                ? data['tiene_deuda_vencida'] == true
                : current.tieneDeudaVencida ||
                      data['tiene_deuda_vencida'] == true;
            final active = data['ultimo_cambio_comercial'] is Map
                ? data['estado'] == true
                : current.active && data['estado'] == true;
            if (debt == current.tieneDeudaVencida && active == current.active) {
              return;
            }
            _currentUser = current.copyWith(
              tieneDeudaVencida: debt,
              active: active,
            );
            _accounts[current.email.toLowerCase()]?.user = _currentUser!;
            notifyListeners();
          },
          onError: (Object error) {
            // Un fallo de lectura nunca regulariza la cuenta; el backend sigue validando.
            debugPrint('No se pudo actualizar el estado comercial: $error');
          },
        );
  }

  AppUser _appUserFrom(
    String id,
    Map<String, dynamic> data, {
    required String fallbackEmail,
    required UserRole role,
  }) {
    final name = _pickText(data, const [
      'nombre',
      'nombre_completo',
      'nombres',
      'name',
    ]);
    final email = _pickText(data, const [
      'correo',
      'email',
      'correo_electronico',
    ]);
    return AppUser(
      id: id,
      name: name.isEmpty ? fallbackEmail : name,
      email: email.isEmpty ? fallbackEmail : email,
      phone: _pickText(data, const ['telefono', 'celular', 'phone']),
      role: role,
      active: _isActive(data),
      address: _pickText(data, const [
        'direccion',
        'dirección',
        'direccion_entrega',
        'address',
      ]),
      tieneDeudaVencida: _isTrue(
        data['tiene_deuda_vencida'] ?? data['deuda_vencida'],
      ),
    );
  }

  UserRole? _roleFrom(Map<String, dynamic> data) {
    final raw = _pickText(data, const ['rol', 'role', 'tipo_usuario']);
    return switch (raw.toLowerCase()) {
      'cliente' || 'farmacia' => UserRole.cliente,
      'vendedor' => UserRole.vendedor,
      'repartidor' => UserRole.repartidor,
      'administrador' || 'admin' => UserRole.administrador,
      _ => null,
    };
  }

  bool _isActive(Map<String, dynamic> data) {
    final value = data['estado'] ?? data['activo'] ?? data['active'];
    if (value == null) return true;
    return _isTrue(value);
  }

  /// Interpreta banderas booleanas o sus equivalentes en texto.
  bool _isTrue(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      return normalized == 'true' ||
          normalized == 'activo' ||
          normalized == 'activa' ||
          normalized == '1' ||
          normalized == 'si' ||
          normalized == 'sí';
    }
    return false;
  }

  String _pickText(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return '';
  }

  String _authError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'user-not-found':
      case 'wrong-password':
        return 'Correo o contraseña incorrectos.';
      case 'invalid-email':
        return 'El correo electrónico no es válido.';
      case 'email-already-in-use':
        return 'Ya existe una cuenta con ese correo electrónico.';
      case 'user-disabled':
        return 'Esta cuenta está deshabilitada.';
      case 'weak-password':
        return 'La contraseña es demasiado débil.';
      case 'too-many-requests':
        return 'Demasiados intentos. Inténtalo más tarde.';
      case 'network-request-failed':
        return 'No se pudo conectar. Revisa tu conexión a Internet.';
      case 'operation-not-allowed':
        return 'El inicio de sesión por correo y contraseña no está habilitado.';
      default:
        return 'No se pudo completar la autenticación (${e.code}).';
    }
  }
}
