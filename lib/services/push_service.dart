import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../data/datasources/notification_store.dart';
import '../data/datasources/push_binding_store.dart';
import 'fcm_device_registry.dart';
import 'notification_service.dart';

/// Cliente de notificaciones push (RF-15).
///
/// Registra la instalación en FCM mediante la API vigente `register()` /
/// `onRegistered`, pide permiso, muestra los mensajes en primer plano y
/// conserva el aviso en [NotificationService]. El envío real lo realiza el
/// emisor backend con Firebase Admin.
class PushService {
  PushService._();

  static final PushService instance = PushService._();

  static const String channelId = 'pharmalab_pedidos';
  static const String channelName = 'Pedidos PharmaLab';
  static const String _channelDescription =
      'Cambios de estado y avisos de tus pedidos.';

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  final FcmDeviceRegistry _registry = FcmDeviceRegistry();
  final PushBindingStore _binding = PushBindingStore();
  StreamSubscription<RemoteMessage>? _foreground;
  StreamSubscription<RemoteMessage>? _opened;
  StreamSubscription<String>? _registered;
  StreamSubscription<String>? _unregistered;
  bool _ready = false;
  Future<void>? _initializing;
  String? _fid;
  String? _boundUid;

  /// Vincula la instalación al UID activo. Es idempotente y no lanza.
  Future<void> bindUser(String? uid) async {
    final previous = _boundUid;
    _boundUid = uid;
    await _saveBinding(uid);
    if (uid == null) await _clearLocalNotifications();
    final fid = _fid;
    if (fid == null) return;
    if (previous != null && previous != uid) {
      await _registry.unbind(fid: fid, uid: previous);
    }
    if (uid != null) await _registry.bind(fid: fid, uid: uid);
  }

  /// Desactiva el vínculo antes de cerrar sesión, mientras Auth aún es válido.
  ///
  /// Limpia siempre el vínculo local, aunque el UID en memoria se haya perdido
  /// (por ejemplo, tras restaurar la sesión sin completar el registro FCM): la
  /// privacidad del cliente no depende de que el estado en memoria coincida.
  Future<void> unbindUser(String uid) async {
    _boundUid = null;
    await _saveBinding(null);
    await _clearLocalNotifications();
    final fid = _fid;
    if (fid != null) {
      // No se bloquea el cierre de sesión si Render/Firestore no responde.
      await _registry
          .unbind(fid: fid, uid: uid)
          .timeout(const Duration(seconds: 8), onTimeout: () {});
    }
  }

  Future<void> _saveBinding(String? uid) async {
    try {
      await _binding.save(uid);
    } catch (error) {
      debugPrint('No se pudo guardar el vínculo FCM: ${error.runtimeType}');
    }
  }

  Future<void> _clearLocalNotifications() async {
    try {
      await _local.cancelAll();
    } catch (error) {
      debugPrint('No se pudieron limpiar los avisos: ${error.runtimeType}');
    }
  }

  String? get boundUid => _boundUid;

  /// Firebase Installation ID de esta instalación, disponible tras [initialize].
  String? get fid => _fid;

  /// Token de registro FCM para la prueba manual desde Firebase Console.
  /// Solo existe en compilaciones debug y nunca se escribe en logs.
  Future<String?> debugToken() async {
    if (!kDebugMode) return null;
    try {
      // ignore: deprecated_member_use
      return await FirebaseMessaging.instance.getToken();
    } catch (error) {
      debugPrint('Token FCM no disponible: ${error.runtimeType}');
      return null;
    }
  }

  bool get isReady => _ready;

  /// Solo un mensaje dirigido explícitamente al UID activo puede mostrarse.
  @visibleForTesting
  static bool belongsToUser(String? targetUid, String? currentUid) =>
      targetUid != null &&
      targetUid.trim().isNotEmpty &&
      currentUid != null &&
      targetUid == currentUid;

  /// Procesa un mensaje de datos con la aplicación en segundo plano o cerrada.
  ///
  /// Android no muestra nada por sí solo porque el emisor envía mensajes sin
  /// bloque `notification`. Antes de crear el aviso local se comprueba el UID
  /// persistido: si la instalación ya no pertenece a esa cuenta, el mensaje se
  /// descarta sin dejar rastro visible.
  static Future<void> handleBackgroundMessage(RemoteMessage message) async {
    final target = message.data['uid']?.toString();
    final body =
        message.data['mensaje']?.toString() ?? message.notification?.body ?? '';
    if (target == null || target.trim().isEmpty || body.trim().isEmpty) return;

    final binding = PushBindingStore();
    String? current;
    try {
      current = await binding.read();
    } catch (error) {
      // Sin vínculo verificable no se muestra nada (privacidad primero).
      debugPrint('No se pudo leer el vínculo FCM: ${error.runtimeType}');
      return;
    }
    if (!belongsToUser(target, current)) return;

    final order = _orderOfData(message);
    await _recordInBackground(current!, body, order);
    await _showInBackground(message, body, order);
  }

  static String _orderOfData(RemoteMessage message) =>
      (message.data['pedido_numero'] ?? message.data['pedido'] ?? '')
          .toString();

  static String _titleOfData(RemoteMessage message) =>
      message.data['titulo']?.toString() ??
      message.notification?.title ??
      'PharmaLab';

  static Future<void> _recordInBackground(
    String uid,
    String body,
    String order,
  ) async {
    final store = SqliteNotificationStore();
    try {
      final items = await store.read(uid);
      items.insert(
        0,
        AppNotification(
          orderNumber: order,
          status: null,
          message: body,
          createdAt: DateTime.now(),
        ),
      );
      await store.write(uid, items.take(100).toList(growable: false));
    } catch (error) {
      debugPrint(
        'No se pudo guardar el aviso en segundo plano: '
        '${error.runtimeType}',
      );
    } finally {
      await store.close();
    }
  }

  static Future<void> _showInBackground(
    RemoteMessage message,
    String body,
    String order,
  ) async {
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_pharmalab'),
        ),
      );
      final android = plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: _channelDescription,
          importance: Importance.high,
        ),
      );
      await plugin.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(1 << 31),
        title: _titleOfData(message),
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: _channelDescription,
            importance: Importance.high,
            priority: Priority.high,
            icon: 'ic_stat_pharmalab',
          ),
        ),
        payload: order,
      );
    } catch (error) {
      debugPrint(
        'No se pudo mostrar el aviso en segundo plano: '
        '${error.runtimeType}',
      );
    }
  }

  /// Inicializa FCM y las notificaciones locales. Es idempotente y no lanza:
  /// si el dispositivo no soporta push, la app sigue funcionando.
  Future<void> initialize() {
    if (_ready && _fid != null) return Future<void>.value();
    return _initializing ??= _initialize().whenComplete(() {
      _initializing = null;
    });
  }

  Future<void> _initialize() async {
    try {
      const android = AndroidInitializationSettings('ic_stat_pharmalab');
      const ios = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _local.initialize(
        settings: const InitializationSettings(android: android, iOS: ios),
      );
      await _createChannel();

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // El listener se registra antes de `register()` para no perder el FID.
      // Un intento previo fallido no debe dejar listeners duplicados.
      await _registered?.cancel();
      await _unregistered?.cancel();
      await _foreground?.cancel();
      await _opened?.cancel();
      _registered = messaging.onRegistered.listen(_onRegistered);
      _unregistered = messaging.onUnregistered.listen(_onUnregistered);
      _foreground = FirebaseMessaging.onMessage.listen(_onForeground);
      _opened = FirebaseMessaging.onMessageOpenedApp.listen(_record);
      await messaging.register().timeout(const Duration(seconds: 20));

      final initial = await messaging.getInitialMessage();
      if (initial != null) _record(initial);
      _ready = true;
    } catch (error) {
      _ready = false;
      final code = error is FirebaseException ? error.code : error.runtimeType;
      debugPrint('FCM no disponible: $code');
    }
  }

  Future<void> _onRegistered(String fid) async {
    _fid = fid;
    final uid = _boundUid;
    if (uid != null) await _registry.bind(fid: fid, uid: uid);
  }

  Future<void> _onUnregistered(String fid) async {
    if (_fid == fid) _fid = null;
  }

  Future<void> _createChannel() async {
    final android = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        channelId,
        channelName,
        description: _channelDescription,
        importance: Importance.high,
      ),
    );
  }

  Future<void> _onForeground(RemoteMessage message) async {
    if (!_isForCurrentUser(message)) return;
    final title = _titleOf(message);
    final body = _bodyOf(message);
    if (body.isEmpty) return;
    _record(message, bodyOverride: body);
    try {
      await _local.show(
        id: body.hashCode,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: _channelDescription,
            importance: Importance.high,
            priority: Priority.high,
            icon: 'ic_stat_pharmalab',
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: _orderOf(message),
      );
    } catch (error) {
      debugPrint('No se pudo mostrar la notificación: ${error.runtimeType}');
    }
  }

  void _record(RemoteMessage message, {String? bodyOverride}) {
    if (!_isForCurrentUser(message)) return;
    final body = bodyOverride ?? _bodyOf(message);
    if (body.isEmpty) return;
    NotificationService.instance.recordPush(
      message: body,
      orderNumber: _orderOf(message),
    );
  }

  bool _isForCurrentUser(RemoteMessage message) =>
      belongsToUser(message.data['uid']?.toString(), _boundUid);

  String _titleOf(RemoteMessage message) =>
      message.notification?.title ??
      message.data['titulo']?.toString() ??
      'PharmaLab';

  String _bodyOf(RemoteMessage message) =>
      message.notification?.body ?? message.data['mensaje']?.toString() ?? '';

  String _orderOf(RemoteMessage message) =>
      (message.data['pedido'] ?? message.data['pedido_numero'] ?? '')
          .toString();

  void dispose() {
    unawaited(_foreground?.cancel());
    unawaited(_opened?.cancel());
    unawaited(_registered?.cancel());
    unawaited(_unregistered?.cancel());
    _foreground = null;
    _opened = null;
    _registered = null;
    _unregistered = null;
    _ready = false;
  }
}
