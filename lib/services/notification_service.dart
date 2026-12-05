import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/datasources/notification_store.dart';
import '../models/app_notification.dart';
import '../models/order.dart';

export '../models/app_notification.dart';

/// Conserva el historial de avisos de pedidos (RF-15).
///
/// El servicio escucha (es invocado por) los cambios de estado del pedido y
/// publica un aviso. La capa de UI decide cómo mostrarlo (SnackBar o
/// notificación local). El historial se aísla por UID y se persiste en SQLite
/// para sobrevivir al cierre de la aplicación.
class NotificationService extends ChangeNotifier {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const int _maxHistory = 50;

  final List<AppNotification> _history = [];
  NotificationStore? _store;
  Future<void> _writes = Future<void>.value();
  AppNotification? _latest;
  String? _uid;

  /// Conecta el almacenamiento durable. Sin store el servicio funciona en
  /// memoria, útil para pruebas y para el modo local de demostración.
  void attachStore(NotificationStore store) {
    _store = store;
  }

  /// Vincula el historial visible al UID en sesión. Al cerrar sesión se limpia
  /// la vista en memoria, pero nunca se mezcla con otra cuenta.
  void bindUser(String? uid) {
    if (_uid == uid) return;
    _uid = uid;
    _history.clear();
    _latest = null;
    notifyListeners();
    if (uid != null) unawaited(_load(uid));
  }

  String? get uid => _uid;

  /// Espera las escrituras encadenadas. Solo para pruebas y cierre ordenado.
  @visibleForTesting
  Future<void> flush() => _writes;

  List<AppNotification> get history => List.unmodifiable(_history);

  AppNotification? get latest => _latest;

  bool get hasUnread => _latest != null;

  int get unreadCount => _history.where((item) => !item.read).length;

  /// Vuelve a leer el historial persistido del UID activo. Se usa al volver a
  /// primer plano, porque un aviso en segundo plano se guarda desde otro
  /// isolate y este servicio no se entera por eventos en memoria.
  Future<void> refresh() async {
    final uid = _uid;
    if (uid == null) return;
    await _load(uid);
  }

  Future<void> _load(String uid) async {
    final store = _store;
    if (store == null) return;
    try {
      final items = await store.read(uid);
      if (_uid != uid) return;
      _history
        ..clear()
        ..addAll(items);
      // No se reemite el SnackBar de avisos antiguos al restaurar la cuenta.
      _latest = null;
      notifyListeners();
    } catch (error) {
      debugPrint('No se pudo cargar el historial: ${error.runtimeType}');
    }
  }

  /// Registra el aviso producido por una transición de estado.
  void notifyOrderStatus(PharmacyOrder order, OrderStatus previous) {
    if (previous == order.status) return;
    final message = _messageFor(order, previous);
    if (message == null) return;

    _insert(
      AppNotification(
        orderNumber: order.number,
        status: order.status,
        message: message,
        createdAt: DateTime.now(),
      ),
    );
  }

  /// Registra un mensaje push recibido del servidor (FCM).
  void recordPush({
    required String message,
    String orderNumber = '',
    OrderStatus? status,
  }) {
    if (message.trim().isEmpty) return;
    _insert(
      AppNotification(
        orderNumber: orderNumber,
        status: status,
        message: message.trim(),
        createdAt: DateTime.now(),
      ),
    );
  }

  void _insert(AppNotification notification) {
    _history.insert(0, notification);
    if (_history.length > _maxHistory) _history.removeLast();
    _latest = notification;
    _persist();
    notifyListeners();
  }

  /// Marca todos los avisos como leídos al abrir el historial.
  void markAllRead() {
    if (!_history.any((item) => !item.read)) return;
    for (var index = 0; index < _history.length; index++) {
      _history[index] = _history[index].copyWith(read: true);
    }
    _latest = null;
    _persist();
    notifyListeners();
  }

  void clear() {
    _history.clear();
    _latest = null;
    final uid = _uid;
    if (uid != null) {
      final store = _store;
      if (store != null) {
        _writes = _writes
            .then((_) => store.clear(uid))
            .catchError((Object error) {
              debugPrint('No se pudo borrar el historial: ${error.runtimeType}');
            });
      }
    }
    notifyListeners();
  }

  void _persist() {
    final uid = _uid;
    final store = _store;
    if (uid == null || store == null) return;
    final snapshot = List<AppNotification>.from(_history);
    _writes = _writes
        .then((_) => store.write(uid, snapshot))
        .catchError((Object error) {
          debugPrint('No se pudo guardar el historial: ${error.runtimeType}');
        });
  }

  String? _messageFor(PharmacyOrder order, OrderStatus previous) {
    final number = order.number;
    return switch (order.status) {
      OrderStatus.pendiente => 'Pedido $number recibido y en revisión.',
      OrderStatus.aprobado =>
        order.scheduledFor != null
            ? 'Pedido $number reprogramado para el '
                  '${_shortDate(order.scheduledFor!)}. Vuelve a estar aprobado.'
            : 'Pedido $number aprobado. Ya puede asignarse un repartidor.',
      OrderStatus.enRuta =>
        'Pedido $number en ruta con ${order.driverName ?? 'un repartidor'}.',
      OrderStatus.entregado => 'Pedido $number entregado correctamente.',
      OrderStatus.reprogramado =>
        'Pedido $number reprogramado: '
            '${order.failureReason ?? 'la entrega no se completó'}. '
            'El vendedor asignará una nueva fecha.',
      OrderStatus.fallida => 'Pedido $number con entrega fallida.',
      OrderStatus.cancelado => 'Pedido $number cancelado.',
    };
  }

  String _shortDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}
