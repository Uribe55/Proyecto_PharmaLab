import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'firebase_options.dart';
import 'data/datasources/cart_store.dart';
import 'data/datasources/notification_store.dart';
import 'data/datasources/offline_action_store.dart';
import 'data/datasources/session_profile_store.dart';
import 'screens/bootstrap_screen.dart';
import 'services/cart_service.dart';
import 'services/connectivity_monitor.dart';
import 'services/notification_service.dart';
import 'services/pharma_service.dart';
import 'services/push_service.dart';
import 'services/sync_service.dart';
import 'services/firebase_environment.dart';
import 'theme/app_theme.dart';

/// Procesa mensajes FCM con la app en segundo plano o cerrada.
///
/// Debe ser una función de nivel superior y estar registrada antes de
/// `runApp`. El emisor envía solo datos; aquí se verifica el UID vinculado
/// antes de mostrar la notificación local.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await PushService.handleBackgroundMessage(message);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  CartService.instance.attachStore(SqliteCartStore());
  // El historial de avisos se guarda por UID y no se mezcla entre cuentas.
  NotificationService.instance.attachStore(SqliteNotificationStore());
  // Perfil local mínimo para que el repartidor pueda reabrir su módulo sin
  // red durante 72 horas. Nunca autoriza escrituras por sí solo.
  PharmaService.instance.attachProfileStore(SqliteSessionProfileStore());
  // Cola durable de entregas: sobrevive al cierre y se reproduce contra
  // Firestore al recuperar la conexión, solo tras revalidar la sesión.
  SyncService.instance.attachDurable(
    store: SqliteOfflineActionStore(),
    runner: SyncService.instance.runRemoteAction,
    sessionValidator: () => PharmaService.instance.revalidateSession(),
  );
  await ConnectivityMonitor().start();
  runApp(const PharmaLabApp());
}

class PharmaLabApp extends StatefulWidget {
  const PharmaLabApp({super.key});

  @override
  State<PharmaLabApp> createState() => _PharmaLabAppState();
}

class _PharmaLabAppState extends State<PharmaLabApp>
    with WidgetsBindingObserver {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.addListener(_onNotification);
    PharmaService.instance.addListener(_onSessionChanged);
    _onSessionChanged();
    if (PharmaService.instance.usesFirebase) {
      unawaited(PushService.instance.initialize());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NotificationService.instance.removeListener(_onNotification);
    PharmaService.instance.removeListener(_onSessionChanged);
    PushService.instance.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Un aviso recibido con la app cerrada se guarda desde otro isolate;
    // al volver se recarga el historial del UID activo.
    if (state == AppLifecycleState.resumed) {
      unawaited(NotificationService.instance.refresh());
    }
  }

  /// Mantiene el historial y el registro FCM aislados por UID.
  void _onSessionChanged() {
    final uid = PharmaService.instance.uid;
    NotificationService.instance.bindUser(uid);
    if (PharmaService.instance.usesFirebase) {
      unawaited(PushService.instance.bindUser(uid));
    }
  }

  /// RF-15: muestra la notificación simulada de cambio de estado.
  void _onNotification() {
    final notification = NotificationService.instance.latest;
    if (notification == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final messenger = _messengerKey.currentState;
      if (messenger == null) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(notification.message),
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (FirebaseEnvironment.sparkDirectBlocked) {
      return MaterialApp(
        title: 'PharmaLab',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        locale: const Locale('es', 'BO'),
        home: const _ConfigurationErrorScreen(),
      );
    }
    return MaterialApp(
      title: 'PharmaLab',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      theme: AppTheme.lightTheme,
      locale: const Locale('es', 'BO'),
      supportedLocales: const [Locale('es', 'BO'), Locale('es'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const BootstrapScreen(),
      builder: (context, child) {
        final service = PharmaService.instance;
        return ListenableBuilder(
          listenable: service,
          builder: (context, _) {
            final page = child ?? const SizedBox.shrink();
            return Column(
              children: [
                if (service.isLoggedIn)
                  Material(
                    color: FirebaseEnvironment.sparkDirectBlocked
                        ? AppColors.dangerBackground
                        : FirebaseEnvironment.sparkDirectUnconfirmed
                        ? const Color(0xFFFFF3D6)
                        : AppColors.approvedBackground,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: Text(
                            FirebaseEnvironment.modeLabel,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: FirebaseEnvironment.sparkDirectBlocked
                                  ? AppColors.danger
                                  : const Color.fromARGB(255, 13, 32, 68),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (service.isLoggedIn && service.isOfflineSession)
                  Material(
                    color: const Color(0xFFFFF3D6),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: Text(
                            'Sesión abierta sin conexión · se validará al recuperar Internet.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color.fromARGB(255, 13, 32, 68),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Expanded(key: const ValueKey('app-navigator'), child: page),
              ],
            );
          },
        );
      },
    );
  }
}

/// Pantalla de bloqueo cuando el build declara Render pero no configuró la
/// API ni autorizó Spark. Evita publicar un flujo Spark accidental.
class _ConfigurationErrorScreen extends StatelessWidget {
  const _ConfigurationErrorScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 56,
              color: AppColors.danger,
            ),
            const SizedBox(height: 16),
            const Text(
              'Configuración de despliegue incompleta',
              textAlign: TextAlign.center,
              style: AppText.h2,
            ),
            const SizedBox(height: 12),
            const Text(
              'Este build está marcado para Render, pero no incluye '
              'PHARMALAB_API_URL. Los pedidos directos desde el cliente '
              'están bloqueados para proteger inventario, FEFO y contadores.\n\n'
              'Compila con:\n'
              'flutter run -t lib/main.dart '
              '--dart-define=PHARMALAB_API_URL=https://pharmlab-api.onrender.com',
              textAlign: TextAlign.center,
              style: AppText.muted,
            ),
            const SizedBox(height: 16),
            const Text(
              'Solo para desarrollo controlado puedes habilitar Spark con '
              '--dart-define=PHARMALAB_ALLOW_SPARK=true. No lo uses en '
              'producción.',
              textAlign: TextAlign.center,
              style: AppText.meta,
            ),
          ],
        ),
      ),
    ),
  );
}
