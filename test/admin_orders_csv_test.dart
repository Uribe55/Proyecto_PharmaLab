import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/models/dashboard_models.dart';
import 'package:proyecto_final_movil/models/order.dart';
import 'package:proyecto_final_movil/services/pharma_service.dart';
import 'package:proyecto_final_movil/utils/admin_orders_csv.dart';
import 'package:proyecto_final_movil/widgets/dashboard/demo_order_export_button.dart';

final period = DateRange(
  start: DateTime(2026, 12, 1),
  end: DateTime(2026, 12, 4, 23, 59),
);

final startInstant = DateTime.utc(2026, 12, 1, 4);
final endInstant = DateTime.utc(2026, 12, 5, 3, 59);

DashboardOrder order(
  String number, {
  DateTime? createdAt,
  double? total,
  bool lines = true,
}) => DashboardOrder(
  id: 'identificador-interno',
  number: number,
  status: OrderStatus.enRuta,
  pharmacyName: 'Nombre privado',
  contactPhone: '555-123',
  createdAt: createdAt,
  declaredTotal: total,
  items: lines
      ? const [
          DashboardOrderLine(
            productId: 'PROD001',
            name: 'Reactivo',
            quantity: 3,
            unitPrice: 7.98,
          ),
        ]
      : const [],
);

void main() {
  test('CSV remoto conserva la hora de pared ya normalizada por el panel', () {
    final csv = AdminOrdersCsv.build(
      [order('PED010', createdAt: DateTime.utc(2026, 12, 2, 12), total: 10)],
      period,
      filenamePrefix: 'pharmalab-pedidos',
      datesAreBoliviaWallTime: true,
    )!;
    expect(csv.rows, 1);
    expect(utf8.decode(csv.bytes), contains('2026-12-02T12:00:00-04:00'));
  });

  test('Expone filas individuales del período y el origen del importe', () {
    final csv = AdminOrdersCsv.build([
      order('PED001', total: 12.34, createdAt: startInstant),
      order('PED002', createdAt: endInstant),
      order('PED003', createdAt: startInstant, lines: false),
      order('FUERA', createdAt: DateTime.utc(2026, 12, 1, 3, 59)),
      order('DESCONOCIDA'),
    ], period)!;

    expect(csv.rows, 3);
    expect(csv.filename, 'pharmalab-demo-pedidos_2026-12-01_2026-12-04.csv');
    expect(csv.bytes.take(3), [0xef, 0xbb, 0xbf]);
    final content = utf8.decode(csv.bytes);
    expect(
      content,
      contains(
        'PED001;2026-12-01T00:00:00-04:00;En ruta;1;3;12.34;registrado\r\n',
      ),
    );
    expect(
      content,
      contains(
        'PED002;2026-12-04T23:59:00-04:00;En ruta;1;3;23.94;calculado_lineas',
      ),
    );
    expect(content, contains('PED003;2026-12-01T00:00:00-04:00;En ruta;;;;'));
    for (final value in [
      'FUERA',
      'DESCONOCIDA',
      'Nombre privado',
      '555-123',
      'identificador-interno',
    ]) {
      expect(content, isNot(contains(value)));
    }
  });

  test('CSV real usa nombre propio sin exponer datos personales', () {
    final csv = AdminOrdersCsv.build(
      [order('PED009', createdAt: startInstant, total: 42.5)],
      period,
      filenamePrefix: 'pharmalab-pedidos',
    )!;
    expect(csv.filename, 'pharmalab-pedidos_2026-12-01_2026-12-04.csv');
    final content = utf8.decode(csv.bytes);
    expect(content, contains('PED009;'));
    expect(content, isNot(contains('Nombre privado')));
    expect(content, isNot(contains('555-123')));
    expect(
      () => AdminOrdersCsv.build([], period, filenamePrefix: '../archivo'),
      throwsFormatException,
    );
  });

  test('Conserva UTF-8, tildes, comillas, delimitadores y saltos', () {
    final csv = AdminOrdersCsv.build([
      order('Ágil;"doble"\nlínea', createdAt: startInstant),
    ], period)!;
    expect(utf8.decode(csv.bytes), contains('"Ágil;""doble""\nlínea";'));
  });

  test('Neutraliza prefijos de fórmula incluso con espacios o tabulación', () {
    final numbers = ['=1+1', ' +1', '-1', '@SUMA(A1)', '\t=1', '\uFEFF=1'];
    final csv = AdminOrdersCsv.build(
      numbers.map((number) => order(number, createdAt: startInstant)),
      period,
    )!;
    for (final number in numbers) {
      expect(utf8.decode(csv.bytes), contains("'$number;"));
    }
  });

  test('Maneja lista vacía, rangos inválidos e importes no finitos', () {
    expect(AdminOrdersCsv.build([], period), isNull);
    expect(
      () => AdminOrdersCsv.build(
        [],
        DateRange(start: period.end, end: period.start),
      ),
      throwsFormatException,
    );
    expect(
      () => AdminOrdersCsv.build([
        order('PED01', createdAt: startInstant, total: double.infinity),
      ], period),
      throwsFormatException,
    );
  });

  test('Serializa 5000 pedidos de prueba', () {
    final csv = AdminOrdersCsv.build(
      List.generate(5000, (i) => order('PED$i', createdAt: startInstant)),
      period,
    )!;
    expect(csv.rows, 5000);
    expect(utf8.decode(csv.bytes).split('\r\n').length, 5002);
  });

  testWidgets('Acceso local por rol y respuesta del selector de archivos', (
    tester,
  ) async {
    final service = PharmaService.instance;
    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = MethodChannel('pharmalab/report_files');
    var saves = 0;
    var fail = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'saveCsv');
      expect(call.arguments['filename'], endsWith('.csv'));
      saves++;
      if (fail) throw PlatformException(code: 'write_failed');
      return true;
    });
    addTearDown(() async {
      messenger.setMockMethodCallHandler(channel, null);
      await service.logout();
    });

    Future<void> logIn(String role) async {
      final user = PharmaService.demoUsers.firstWhere(
        (user) => user.role.name == role,
      );
      await service.login(
        email: user.email,
        password: PharmaService.demoPassword,
      );
    }

    Future<void> show(DashboardOrigin origin, List<DashboardOrder> orders) =>
        tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DemoOrderExportButton(
                orders: orders,
                period: period,
                origin: origin,
              ),
            ),
          ),
        );
    final action = find.text('Exportar pedidos demo (CSV)');
    final orders = [order('PED001', createdAt: startInstant)];

    await logIn('vendedor');
    await show(DashboardOrigin.local, orders);
    expect(action, findsNothing);
    await service.logout();

    await logIn('administrador');
    await show(DashboardOrigin.firestore, orders);
    expect(action, findsNothing);
    await show(DashboardOrigin.localFallback, orders);
    expect(action, findsNothing);

    await show(DashboardOrigin.local, []);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(
      find.text('No hay pedidos de demostración en este período.'),
      findsOneWidget,
    );
    expect(saves, 0);

    await tester.pumpWidget(const SizedBox());
    await show(DashboardOrigin.local, orders);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('CSV demo guardado · 1 pedido.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await show(DashboardOrigin.local, orders);
    fail = true;
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(
      find.text('No se pudo guardar el CSV en la ubicación elegida.'),
      findsOneWidget,
    );
    expect(saves, 2);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
