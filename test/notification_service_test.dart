import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/data/datasources/notification_store.dart';
import 'package:proyecto_final_movil/models/order.dart';
import 'package:proyecto_final_movil/services/notification_service.dart';

class _MemoryStore implements NotificationStore {
  final Map<String, List<AppNotification>> data = {};

  @override
  Future<List<AppNotification>> read(String uid) async =>
      List<AppNotification>.from(data[uid] ?? const []);

  @override
  Future<void> write(String uid, List<AppNotification> notifications) async {
    data[uid] = List<AppNotification>.from(notifications);
  }

  @override
  Future<void> clear(String uid) async => data.remove(uid);
}

PharmacyOrder _order(OrderStatus status, {String number = 'PED001'}) =>
    PharmacyOrder(
      number: number,
      createdAt: DateTime(2026, 12, 4, 9),
      status: status,
      items: const [],
      pharmacyName: 'Farmacia Uno',
      address: 'Av. Siempre Viva 123',
      contactName: 'Ana',
      contactPhone: '70000000',
    );

void main() {
  final service = NotificationService.instance;

  setUp(() async {
    service.attachStore(_MemoryStore());
    service.bindUser(null);
    service.clear();
    await service.flush();
  });

  test('persiste el aviso y lo restaura al volver a la misma cuenta', () async {
    service.bindUser('uid-1');
    await pumpEventQueue();
    service.recordPush(message: 'Pedido PED001 aprobado', orderNumber: 'PED001');
    await service.flush();
    expect(service.history, hasLength(1));
    expect(service.unreadCount, 1);

    service.bindUser(null);
    service.bindUser('uid-1');
    await pumpEventQueue();
    expect(service.history.single.message, 'Pedido PED001 aprobado');
    expect(service.unreadCount, 1);
  });

  test('no mezcla historiales entre cuentas', () async {
    service.bindUser('uid-1');
    await pumpEventQueue();
    service.recordPush(message: 'Cuenta uno');
    await service.flush();

    service.bindUser('uid-2');
    await pumpEventQueue();
    expect(service.history, isEmpty);
    service.recordPush(message: 'Cuenta dos');
    await service.flush();

    service.bindUser('uid-1');
    await pumpEventQueue();
    expect(service.history.single.message, 'Cuenta uno');
  });

  test('marca como leídos y conserva el estado en el almacenamiento', () async {
    service.bindUser('uid-1');
    await pumpEventQueue();
    service.recordPush(message: 'Nuevo pedido');
    await service.flush();

    service.markAllRead();
    await service.flush();
    expect(service.unreadCount, 0);

    service.bindUser(null);
    service.bindUser('uid-1');
    await pumpEventQueue();
    expect(service.unreadCount, 0);
  });

  test('solo registra transiciones reales de estado', () async {
    service.bindUser('uid-1');
    await pumpEventQueue();

    final approved = _order(OrderStatus.aprobado);
    service.notifyOrderStatus(approved, OrderStatus.aprobado);
    expect(service.history, isEmpty);

    service.notifyOrderStatus(approved, OrderStatus.pendiente);
    expect(service.history, hasLength(1));
    expect(service.history.single.status, OrderStatus.aprobado);
    expect(service.history.single.orderNumber, 'PED001');
  });

  test('descarta mensajes vacíos y limita el historial a 50', () async {
    service.bindUser('uid-1');
    await pumpEventQueue();

    service.recordPush(message: '   ');
    expect(service.history, isEmpty);

    for (var index = 0; index < 60; index++) {
      service.recordPush(message: 'Aviso $index');
    }
    expect(service.history, hasLength(50));
    expect(service.history.first.message, 'Aviso 59');
  });
}
