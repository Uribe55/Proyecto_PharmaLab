import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/data/datasources/notification_store.dart';
import 'package:proyecto_final_movil/models/app_notification.dart';
import 'package:proyecto_final_movil/models/order.dart';
import 'package:proyecto_final_movil/services/push_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

AppNotification _notice(
  String message, {
  String order = 'PED001',
  OrderStatus? status,
  DateTime? at,
  bool read = false,
}) => AppNotification(
  orderNumber: order,
  status: status,
  message: message,
  createdAt: at ?? DateTime(2026, 12, 4, 10),
  read: read,
);

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory directory;
  late SqliteNotificationStore store;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('pharmalab-notify-');
    store = SqliteNotificationStore(
      factory: databaseFactoryFfi,
      path: '${directory.path}/notifications.db',
      singleInstance: false,
    );
  });

  tearDown(() async {
    await store.close();
    await directory.delete(recursive: true);
  });

  test('Guarda y recupera el historial en orden descendente', () async {
    await store.write('uid-1', [
      _notice('Primero', at: DateTime(2026, 12, 4, 9)),
      _notice('Segundo', at: DateTime(2026, 12, 4, 11)),
      _notice('Tercero', at: DateTime(2026, 12, 4, 10)),
    ]);

    final items = await store.read('uid-1');
    expect(items.map((item) => item.message), [
      'Segundo',
      'Tercero',
      'Primero',
    ]);
    expect(items.first.status, isNull);
  });

  test('Aísla el historial por UID', () async {
    await store.write('uid-1', [_notice('Cuenta uno')]);
    await store.write('uid-2', [_notice('Cuenta dos')]);

    expect((await store.read('uid-1')).single.message, 'Cuenta uno');
    expect((await store.read('uid-2')).single.message, 'Cuenta dos');
    expect(await store.read('uid-3'), isEmpty);
  });

  test('Conserva estado, lectura y número de pedido', () async {
    await store.write('uid-1', [
      _notice(
        'Pedido aprobado',
        order: 'PED009',
        status: OrderStatus.aprobado,
        read: true,
      ),
    ]);

    final item = (await store.read('uid-1')).single;
    expect(item.orderNumber, 'PED009');
    expect(item.status, OrderStatus.aprobado);
    expect(item.read, isTrue);
    expect(item.createdAt, DateTime(2026, 12, 4, 10));
  });

  test('Limita el historial y permite borrarlo por UID', () async {
    await store.write('uid-1', [
      for (var index = 0; index < 120; index++)
        _notice('Aviso $index', at: DateTime(2026, 12, 4, 10, index)),
    ]);
    expect((await store.read('uid-1')).length, 100);

    await store.clear('uid-1');
    expect(await store.read('uid-1'), isEmpty);
  });

  test('Sobrescribe el historial del mismo UID sin mezclar cuentas', () async {
    await store.write('uid-1', [_notice('Viejo')]);
    await store.write('uid-1', [_notice('Nuevo')]);
    await store.write('uid-2', [_notice('Otra cuenta')]);

    expect((await store.read('uid-1')).single.message, 'Nuevo');
    expect((await store.read('uid-2')).single.message, 'Otra cuenta');
  });

  test('Un mensaje push solo pertenece al UID destinatario', () {
    expect(PushService.belongsToUser('uid-1', 'uid-1'), isTrue);
    expect(PushService.belongsToUser('uid-1', 'uid-2'), isFalse);
    expect(PushService.belongsToUser(null, 'uid-1'), isFalse);
    expect(PushService.belongsToUser('', 'uid-1'), isFalse);
    expect(PushService.belongsToUser('uid-1', null), isFalse);
  });
}
