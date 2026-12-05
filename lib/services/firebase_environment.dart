import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Modo de ejecución efectivo de la aplicación.
enum ExecutionMode {
  /// Firebase Emulator Suite con datos ficticios.
  emulator,

  /// Firebase real con pedidos a través del backend Render.
  render,

  /// Firebase real con escritura directa desde el cliente (Spark).
  spark,
}

/// Selección de servicios: Firebase real por defecto o emulador explícito.
class FirebaseEnvironment {
  static bool _emulatorsConfigured = false;
  static FirebaseApp? _emulatorApp;
  static String? emulatorHost;
  static bool get emulatorOrdersEnabled => _emulatorsConfigured;

  /// URL del backend Render. Su presencia activa el modo de pedidos externos.
  static const apiUrl = String.fromEnvironment('PHARMALAB_API_URL');

  /// Autoriza explícitamente la escritura directa de pedidos desde el cliente.
  ///
  /// Debe permanecer en `false` para despliegues con Render: el backend es el
  /// único que aplica FEFO, transacciones y contadores. Solo se activa para
  /// desarrollo local o demostraciones controladas.
  static const allowSpark = bool.fromEnvironment('PHARMALAB_ALLOW_SPARK');

  /// Despliegue declarado por el build (`render`, `spark` o vacío).
  static const deployment = String.fromEnvironment('PHARMALAB_DEPLOYMENT');

  static bool get externalOrdersEnabled => apiUrl.isNotEmpty;

  static bool get multiOrdersEnabled =>
      emulatorOrdersEnabled || externalOrdersEnabled;

  /// `true` cuando el build declara Render pero no configuró la API ni
  /// autorizó Spark. En ese caso se bloquea el pedido directo para evitar
  /// publicar un flujo Spark accidental en producción.
  static bool get sparkDirectBlocked => sparkDirectBlockedFor(
    deployment: deployment,
    externalOrders: externalOrdersEnabled,
    allowSpark: allowSpark,
  );

  /// Regla pura reutilizable en pruebas y en la pantalla de configuración.
  static bool sparkDirectBlockedFor({
    required String deployment,
    required bool externalOrders,
    required bool allowSpark,
  }) =>
      deployment.toLowerCase() == 'render' &&
      !externalOrders &&
      !allowSpark;

  /// `true` cuando se usaría Spark directo sin una autorización explícita.
  /// No bloquea por sí solo: sirve para mostrar una advertencia visible.
  static bool get sparkDirectUnconfirmed => sparkDirectUnconfirmedFor(
    emulatorOrders: emulatorOrdersEnabled,
    externalOrders: externalOrdersEnabled,
    allowSpark: allowSpark,
  );

  static bool sparkDirectUnconfirmedFor({
    required bool emulatorOrders,
    required bool externalOrders,
    required bool allowSpark,
  }) =>
      !emulatorOrders && !externalOrders && !allowSpark;

  static ExecutionMode get mode => emulatorOrdersEnabled
      ? ExecutionMode.emulator
      : externalOrdersEnabled
      ? ExecutionMode.render
      : ExecutionMode.spark;

  /// Mensaje único para la franja superior de la aplicación.
  static String get modeLabel => switch (mode) {
    ExecutionMode.emulator =>
      'Entorno local de pruebas · Datos de demostración en Firebase Emulator Suite.',
    ExecutionMode.render =>
      'Firebase real · Pedidos mediante el servidor Render.',
    ExecutionMode.spark => allowSpark
        ? 'Firebase real · Pedidos Spark autorizados para desarrollo.'
        : 'Firebase real · Pedidos Spark sin autorización explícita.',
  };

  static FirebaseFirestore get firestore => _emulatorApp == null
      ? FirebaseFirestore.instance
      : FirebaseFirestore.instanceFor(app: _emulatorApp!);

  static FirebaseAuth get auth => _emulatorApp == null
      ? FirebaseAuth.instance
      : FirebaseAuth.instanceFor(app: _emulatorApp!);

  static Future<void> initializeEmulators(String host) async {
    if (externalOrdersEnabled) {
      throw StateError('No combines PHARMALAB_API_URL con emuladores.');
    }
    if (Firebase.apps.isNotEmpty) {
      throw StateError('Firebase ya fue inicializado.');
    }
    emulatorHost = host;
    _emulatorApp = await Firebase.initializeApp(
      name: 'pharmalab-emulator',
      // El SDK genera las opciones demo con el formato que exige Android.
      demoProjectId: 'demo-pharmalab',
    );
    // El host ya es explícito: 127.0.0.1 para adb reverse en teléfono físico,
    // 10.0.2.2 para Android Emulator. Evitar que el SDK lo reescriba.
    firestore.useFirestoreEmulator(host, 8080, automaticHostMapping: false);
    await auth.useAuthEmulator(host, 9099, automaticHostMapping: false);
    _emulatorsConfigured = true;
  }
}
