import 'order.dart';

/// Notificación local de un cambio de estado de pedido (RF-15).
class AppNotification {
  const AppNotification({
    this.id,
    required this.orderNumber,
    required this.status,
    required this.message,
    required this.createdAt,
    this.read = false,
  });

  final int? id;
  final String orderNumber;

  /// Estado asociado cuando el aviso nace de una transición local. Los
  /// mensajes push externos pueden no traerlo.
  final OrderStatus? status;
  final String message;
  final DateTime createdAt;
  final bool read;

  AppNotification copyWith({bool? read}) => AppNotification(
    id: id,
    orderNumber: orderNumber,
    status: status,
    message: message,
    createdAt: createdAt,
    read: read ?? this.read,
  );
}
