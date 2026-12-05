part of '../pharma_service.dart';

/// Resultado de intentar recuperar la sesión persistida por Firebase Auth.
enum SessionRestoreStatus { restored, offlineRestored, noSession, failed }

class SessionRestoreOutcome {
  const SessionRestoreOutcome(this.status, [this.message]);

  const SessionRestoreOutcome.restored() : this(SessionRestoreStatus.restored);

  /// La sesión se abrió con el perfil local vigente porque no había red.
  const SessionRestoreOutcome.offlineRestored([String? message])
    : this(SessionRestoreStatus.offlineRestored, message);

  const SessionRestoreOutcome.noSession()
    : this(SessionRestoreStatus.noSession);

  const SessionRestoreOutcome.failed(String message)
    : this(SessionRestoreStatus.failed, message);

  final SessionRestoreStatus status;
  final String? message;
}

/// Inicio y cierre de sesión, recuperación y perfil de la farmacia.
mixin _PharmaAuthentication on _PharmaServiceState {
  /// Devuelve `null` si el acceso fue correcto o un mensaje de error.
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    if (!usesFirebase) {
      return _loginLocal(email: email, password: password);
    }
    return _loginWithFirebase(email: email, password: password);
  }

  String? _loginLocal({required String email, required String password}) {
    final normalized = email.trim().toLowerCase();
    final account = _accounts[normalized];
    if (account == null) {
      return 'No encontramos una cuenta con ese correo electrónico.';
    }
    if (account.password != password) {
      return 'La contraseña no es correcta. Inténtalo nuevamente.';
    }
    if (!account.user.active) {
      return 'Esta cuenta está desactivada. Contacta al administrador.';
    }

    _currentUser = account.user;
    _currentPharmacy = account.pharmacy;
    notifyListeners();
    return null;
  }

  Future<String?> _loginWithFirebase({
    required String email,
    required String password,
  }) async {
    var success = false;
    try {
      final pendingLogout = _pendingLogout;
      if (pendingLogout != null) await pendingLogout;
      _clearSession();
      if (_auth.currentUser != null) await _auth.signOut();

      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) return 'No se pudo identificar la cuenta.';

      final error = await _applyRemoteUser(user);
      if (error != null) return error;
      _offlineSession = false;
      _sessionVerified = !_passwordChangeRequired;
      success = true;
      _watchClientCommercialStatus();
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _authError(e);
    } on FirebaseException catch (e) {
      return _firestoreError(e);
    } catch (e) {
      debugPrint('Error de inicio de sesión: ${e.runtimeType}');
      return 'Ocurrió un error al iniciar sesión.';
    } finally {
      if (!success) {
        _clearSession();
        try {
          await _auth.signOut();
        } catch (e) {
          debugPrint(
            'No se pudo cerrar la sesión de Firebase: ${e.runtimeType}',
          );
        }
        notifyListeners();
      }
    }
  }

  /// Recupera la sesión persistida por Firebase Auth.
  ///
  /// Vuelve a leer el perfil y la farmacia desde el servidor para no mezclar
  /// cuentas. Si no hay red, solo el repartidor puede abrir su módulo con un
  /// perfil local vigente (72 horas); cualquier otro rol debe reintentar.
  Future<SessionRestoreOutcome> restoreSession() async {
    if (!usesFirebase) return const SessionRestoreOutcome.noSession();
    var user = _auth.currentUser;
    // En arranque en frío Auth puede tardar en restaurar la sesión.
    user ??= await _auth.authStateChanges().first.timeout(
      const Duration(seconds: 3),
      onTimeout: () => null,
    );
    if (user == null) return const SessionRestoreOutcome.noSession();

    try {
      final error = await _applyRemoteUser(user);
      if (_passwordChangeRequired) {
        notifyListeners();
        return const SessionRestoreOutcome.noSession();
      }
      if (error != null) {
        await _profileStore?.delete(user.uid);
        _clearSession();
        notifyListeners();
        return SessionRestoreOutcome.failed(error);
      }
      _offlineSession = false;
      _sessionVerified = true;
      notifyListeners();
      return const SessionRestoreOutcome.restored();
    } on FirebaseException catch (e) {
      if (_isNetworkError(e.code) && await _restoreOfflineProfile(user.uid)) {
        notifyListeners();
        return const SessionRestoreOutcome.offlineRestored();
      }
      if (e.code == 'permission-denied') {
        await _profileStore?.delete(user.uid);
      }
      _clearSession();
      notifyListeners();
      return SessionRestoreOutcome.failed(
        _isNetworkError(e.code)
            ? 'Sin conexión y sin un perfil local vigente. '
                  'Conéctate para validar tu cuenta.'
            : _firestoreError(e),
      );
    } catch (e) {
      debugPrint('Error al restaurar la sesión: ${e.runtimeType}');
      _clearSession();
      notifyListeners();
      return const SessionRestoreOutcome.failed(
        'No se pudo restaurar la sesión. Inténtalo de nuevo.',
      );
    }
  }

  /// Revalida la sesión contra el servidor antes de sincronizar o escribir.
  ///
  /// Devuelve `false` si no hay red o si la cuenta dejó de ser válida. En el
  /// primer caso conserva la sesión offline y la cola; en el segundo limpia la
  /// sesión y el perfil local. Nunca borra operaciones pendientes.
  Future<bool> revalidateSession() async {
    if (!usesFirebase) return true;
    final user = _auth.currentUser;
    if (user == null) {
      _clearSession();
      notifyListeners();
      return false;
    }
    try {
      final error = await _applyRemoteUser(user);
      if (_passwordChangeRequired) {
        notifyListeners();
        return false;
      }
      if (error != null) {
        await _profileStore?.delete(user.uid);
        _clearSession();
        notifyListeners();
        return false;
      }
      _offlineSession = false;
      _sessionVerified = true;
      notifyListeners();
      return true;
    } on FirebaseException catch (e) {
      if (_isNetworkError(e.code)) return false;
      await _profileStore?.delete(user.uid);
      _clearSession();
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('No se pudo revalidar la sesión: ${e.runtimeType}');
      return false;
    }
  }

  bool _isNetworkError(String code) =>
      code == 'unavailable' ||
      code == 'deadline-exceeded' ||
      code == 'network-request-failed';

  /// Abre el módulo del repartidor con el perfil local si sigue vigente.
  Future<bool> _restoreOfflineProfile(String uid) async {
    final store = _profileStore;
    if (store == null) return false;
    SessionProfile? profile;
    try {
      profile = await store.read(uid);
    } catch (e) {
      debugPrint('No se pudo leer el perfil offline: ${e.runtimeType}');
      return false;
    }
    if (profile == null || profile.uid != uid) return false;
    if (!profile.isValidAt(DateTime.now())) {
      await store.delete(uid);
      return false;
    }
    _currentUser = AppUser(
      id: uid,
      name: profile.name,
      email: profile.email,
      phone: profile.phone,
      role: UserRole.repartidor,
      active: true,
    );
    _currentPharmacy = null;
    _pharmacyId = null;
    _employeeId = profile.employeeId;
    _uid = uid;
    _offlineSession = true;
    _sessionVerified = false;
    return true;
  }

  /// Guarda el perfil local solo para repartidores validados con el servidor.
  Future<void> _persistOfflineProfile() async {
    final store = _profileStore;
    final user = _currentUser;
    final uid = _uid;
    final employee = _employeeId;
    if (store == null || user == null || uid == null) return;
    if (user.role != UserRole.repartidor || employee == null) return;
    try {
      await store.save(
        SessionProfile(
          uid: uid,
          role: user.role.name,
          name: user.name,
          email: user.email,
          phone: user.phone,
          employeeId: employee,
          validatedAt: DateTime.now(),
        ),
      );
    } catch (e) {
      debugPrint('No se pudo guardar el perfil offline: ${e.runtimeType}');
    }
  }

  /// Carga el perfil remoto del usuario autenticado.
  ///
  /// Devuelve `null` si la cuenta es válida o un mensaje de error. No cierra
  /// la sesión de Auth: el llamador decide si corresponde.
  Future<String?> _applyRemoteUser(User user) async {
    final account = await _db
        .collection('usuarios')
        .doc(user.uid)
        .get(const GetOptions(source: Source.server));
    final accountData = account.data();
    if (accountData == null) {
      return 'La cuenta existe, pero falta su perfil en usuarios.';
    }
    if (!_isActive(accountData)) {
      return 'Tu perfil de PharmaLab está inactivo.';
    }

    final userRole = _roleFrom(accountData);
    if (userRole == null) {
      return 'El perfil no tiene un rol válido.';
    }

    final credentialState = accountData['credencial_estado'] ?? 'normal';
    final minimumAuthTime = accountData['credencial_desde'];
    if (userRole.isEmployee && minimumAuthTime is int && minimumAuthTime > 0) {
      final result = await user.getIdTokenResult();
      final authTime = result.authTime;
      if (authTime == null ||
          authTime.millisecondsSinceEpoch ~/ 1000 < minimumAuthTime) {
        return 'La sesión todavía no es válida. Vuelve a iniciar sesión.';
      }
    }
    if (userRole.isEmployee && credentialState != 'normal') {
      return 'Cuenta con credencial pendiente o restringida. Contacta al administrador.';
    }

    _passwordChangeRequired = false;

    final accountEmail =
        (user.email ?? _pickText(accountData, const ['correo', 'email']))
            .trim();
    if (userRole == UserRole.cliente) {
      final pharmacies = await _db
          .collection('farmacia_cliente')
          .where('usuario_id', isEqualTo: user.uid)
          .limit(2)
          .get(const GetOptions(source: Source.server));
      if (pharmacies.docs.isEmpty) {
        return 'Tu cuenta no tiene una farmacia asociada.';
      }
      if (pharmacies.docs.length != 1) {
        return 'La cuenta tiene más de una farmacia asociada. '
            'Debe revisarse la vinculación.';
      }
      final pharmacyDoc = pharmacies.docs.single;
      final data = pharmacyDoc.data();
      if (!_isActive(data)) {
        return 'La farmacia asociada está inactiva.';
      }
      final name = _pickText(data, const ['nombre_farmacia', 'nombre']);
      if (name.isEmpty) return 'Falta el nombre de la farmacia.';
      final responsible = _pickText(data, const [
        'responsable',
        'nombre_responsable',
      ]);
      final profile = PharmacyProfile(
        commercialName: name,
        nit: _pickText(data, const ['nit']),
        responsible: responsible.isEmpty ? 'Sin registrar' : responsible,
        phone: _pickText(data, const ['telefono', 'celular']),
        address: _pickText(data, const ['direccion_fiscal', 'direccion']),
        email: accountEmail,
      );
      _currentPharmacy = profile;
      _pharmacyId = pharmacyDoc.id;
      _employeeId = null;
      _currentUser = AppUser(
        id: user.uid,
        name: responsible.isEmpty ? name : responsible,
        email: accountEmail,
        phone: profile.phone,
        role: UserRole.cliente,
        active: true,
        tieneDeudaVencida:
            accountData['tiene_deuda_vencida'] == true ||
            data['tiene_deuda_vencida'] == true,
      );
    } else {
      final employees = await _db
          .collection('empleado')
          .where('usuario_id', isEqualTo: user.uid)
          .get(const GetOptions(source: Source.server));
      if (employees.docs.length > 1) {
        return 'La cuenta tiene más de un empleado vinculado. Revisa la vinculación.';
      }
      final contact = employees.docs.isEmpty
          ? null
          : employees.docs.single.data();
      // El acceso operativo debe coincidir con el contrato del backend.
      // Se conserva el administrador heredado sin documento EMP.
      if (userRole == UserRole.vendedor || userRole == UserRole.repartidor) {
        if (contact == null ||
            contact['estado'] != true ||
            contact['cargo'] != userRole.label ||
            contact['usuario_id'] != user.uid ||
            (accountData['empleado_id'] != null &&
                accountData['empleado_id'] != employees.docs.single.id)) {
          return 'El empleado no está activo o su vínculo no es válido.';
        }
      }
      _employeeId = employees.docs.isEmpty ? null : employees.docs.single.id;
      _currentPharmacy = null;
      _pharmacyId = null;
      final employeePhone = contact == null
          ? ''
          : _pickText(contact, const ['telefono', 'celular']);
      _currentUser = _appUserFrom(
        user.uid,
        {
          ...accountData,
          if (employeePhone.isNotEmpty) 'telefono': employeePhone,
        },
        fallbackEmail: accountEmail,
        role: userRole,
      );
    }

    _uid = user.uid;
    final key = accountEmail.toLowerCase();
    _accounts[key] = _Account(
      user: _currentUser!,
      pharmacy: _currentPharmacy,
      remote: true,
    );
    _watchClientCommercialStatus();
    await _persistOfflineProfile();
    // La sesión real no carga semillas ni pedidos de demostración.
    _products.clear();
    _orders.clear();
    return null;
  }

  String _firestoreError(FirebaseException e) {
    if (e.code == 'permission-denied') {
      return 'Firestore denegó el acceso. Revisa las reglas de seguridad.';
    }
    if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
      return 'No se pudo consultar Firestore. Revisa tu conexión.';
    }
    return 'No se pudo consultar el perfil (${e.code}).';
  }

  Future<String?> recoverPassword(String email) async {
    if (!usesFirebase) {
      return 'La recuperación de contraseña requiere conexión a Firebase.';
    }
    final normalized = email.trim().toLowerCase();
    if (RegExp(r'@(ven|rep|admin)\.pharma\.com$').hasMatch(normalized)) {
      return 'La recuperación de contraseñas de empleados no está disponible en esta versión. Contacta al administrador.';
    }
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      // Evita confirmar si un correo tiene cuenta registrada.
      if (e.code == 'user-not-found') return null;
      return _authError(e);
    } catch (_) {
      return 'No se pudo solicitar la recuperación de contraseña.';
    }
  }

  Future<void> logout() async {
    final uid = _uid;
    if (!usesFirebase) {
      // Aunque el modo actual no use FCM, una ejecución anterior pudo dejar un
      // vínculo persistido. Se limpia antes de borrar la sesión local.
      if (uid != null) {
        try {
          await PushService.instance.unbindUser(uid);
        } catch (e) {
          debugPrint('No se pudo desvincular FCM: ${e.runtimeType}');
        }
      }
      _clearSession();
      NotificationService.instance.bindUser(null);
      notifyListeners();
      return;
    }

    // Desactiva la instalación y limpia sus avisos antes de invalidar el token
    // de Auth. Si no hay red, el vínculo local se borra igualmente y el
    // cliente descarta cualquier mensaje dirigido al UID anterior.
    if (uid != null) {
      try {
        await PushService.instance.unbindUser(uid);
      } catch (e) {
        debugPrint('No se pudo desvincular FCM: ${e.runtimeType}');
      }
    }

    _clearSession();
    NotificationService.instance.bindUser(null);
    notifyListeners();
    if (uid != null) {
      try {
        await _profileStore?.delete(uid);
      } catch (e) {
        debugPrint('No se pudo borrar el perfil offline: ${e.runtimeType}');
      }
    }

    final operation = _auth.signOut();
    _pendingLogout = operation;
    try {
      await operation;
    } catch (e) {
      debugPrint('Error al cerrar sesión: ${e.runtimeType}');
    } finally {
      if (identical(_pendingLogout, operation)) _pendingLogout = null;
    }
  }

  /// Actualiza la dirección de la farmacia en sesión y, si es posible,
  /// en el documento `farmacia_cliente` de Firestore.
  void updateAddress(String address) {
    final current = _currentPharmacy;
    if (current == null) return;

    final updated = current.copyWith(address: address.trim());
    _currentPharmacy = updated;

    final account = _accounts[updated.email.toLowerCase()];
    if (account != null) account.pharmacy = updated;

    final pharmacyId = _pharmacyId;
    if (usesFirebase && pharmacyId != null) {
      unawaited(
        _db
            .collection('farmacia_cliente')
            .doc(pharmacyId)
            .update({'direccion_fiscal': updated.address})
            .catchError((Object error) {
              debugPrint('No se pudo actualizar la dirección: $error');
            }),
      );
    }
    notifyListeners();
  }
}
