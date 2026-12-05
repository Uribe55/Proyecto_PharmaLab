import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/data/repositories/logistics_repository.dart';
import 'package:proyecto_final_movil/models/order.dart';
import 'package:proyecto_final_movil/widgets/dashboard/dashboard_kpi_card.dart';
import 'package:proyecto_final_movil/widgets/dashboard/dashboard_layout.dart';
import 'package:proyecto_final_movil/widgets/delivery_card.dart';
import 'package:proyecto_final_movil/widgets/order_list_tile.dart';
import 'package:proyecto_final_movil/widgets/section_header.dart';

void main() {
  Future<void> show(WidgetTester tester, Widget child) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 844);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(padding: const EdgeInsets.all(16), children: [child]),
        ),
      ),
    );
  }

  testWidgets('Pedido histórico conserva importe y fecha desconocida', (
    tester,
  ) async {
    var opened = false;
    await show(
      tester,
      OrderListTile(
        order: PharmacyOrder(
          number: 'PED002',
          createdAt: DateTime(2026),
          createdAtKnown: false,
          status: OrderStatus.reprogramado,
          items: [],
          pharmacyName: 'Farmacia de prueba con un nombre comercial extenso',
          address: '',
          contactName: '',
          contactPhone: '',
          recordedTotal: 123456.78,
        ),
        caption: 'Información guardada',
        onTap: () => opened = true,
      ),
    );
    expect(find.text('Fecha no disponible'), findsOneWidget);
    expect(find.text('Detalle de productos no disponible'), findsOneWidget);
    expect(find.textContaining('123.456,78'), findsOneWidget);
    await tester.tap(find.text('Ver pedido'));
    expect(opened, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Entrega muestra estado legible y conserva ausencias históricas',
    (tester) async {
      await show(
        tester,
        const DeliveryCard(
          delivery: DeliveryRecord('ENT001', {
            'estado': 'en_ruta',
            'pedido_numero': 'PED002',
            'direccion': 'null',
            'productos': [
              {'nombre': 'Reactivo', 'presentacion': null, 'cantidad': 6},
            ],
            'detalles_historicos': [
              {'cantidad_programada': 6, 'cantidad_entregada': null},
            ],
          }),
        ),
      );
      expect(find.text('En ruta'), findsOneWidget);
      expect(find.text('Entrega ENT001'), findsOneWidget);
      expect(find.text('Pedido'), findsOneWidget);
      expect(find.text('PED002'), findsOneWidget);
      expect(find.text('Dirección no registrada'), findsOneWidget);
      await tester.tap(find.text('Ver detalle'));
      await tester.pumpAndSettle();
      expect(find.text('Reactivo'), findsOneWidget);
      expect(find.text('Cantidad: 6'), findsOneWidget);
      expect(find.textContaining('Entregadas: no registradas'), findsOneWidget);
      expect(find.textContaining('null'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Sección y KPI largos usan altura natural a 2×', (tester) async {
    await show(
      tester,
      const Column(
        children: [
          SectionHeader(title: 'Productos destacados', caption: '24 productos'),
          DashboardKpiGrid(
            children: [
              DashboardKpiCard(
                label: 'Importe registrado en el período',
                value: 'Bs 1.234.567,80',
                caption: 'Tendencia respecto al período anterior',
                icon: Icons.paid_outlined,
              ),
            ],
          ),
        ],
      ),
    );
    expect(
      tester.widget<Text>(find.text('Productos destacados')).maxLines,
      isNull,
    );
    expect(tester.widget<Text>(find.text('Bs 1.234.567,80')).maxLines, isNull);
    expect(find.byType(FittedBox), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
