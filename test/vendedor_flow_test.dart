import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:proyecto_final_movil/main.dart';
import 'package:proyecto_final_movil/screens/vendedor/seller_review_screen.dart';
import 'package:proyecto_final_movil/services/pharma_service.dart';

Future<void> _loginAs(WidgetTester tester, String name) async {
  await tester.tap(find.text('Ver'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Iniciar sesión'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('El vendedor aprueba y asigna un pedido', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const PharmaLabApp());
    await tester.pumpAndSettle();
    await _loginAs(tester, 'Ana Vargas');

    expect(find.text('Pedidos de farmacias.'), findsOneWidget);
    final orderNumber = find.text('PL-2026-0841');
    final vertical = find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.scrollUntilVisible(orderNumber, 180, scrollable: vertical);
    await tester.pumpAndSettle();
    expect(orderNumber.hitTestable(), findsOneWidget);

    // Revisión y aprobación (RF-11).
    await tester.tap(orderNumber);
    await tester.pumpAndSettle();
    expect(find.text('Revisión y aprobación'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Verificación de stock'),
      160,
      scrollable: find.descendant(
        of: find.byType(SellerReviewScreen),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Verificación de stock'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Aprobar pedido'),
      160,
      scrollable: find.descendant(
        of: find.byType(SellerReviewScreen),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aprobar pedido'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aprobar'));
    await tester.pumpAndSettle();

    // Asignación de entrega (RF-12).
    expect(find.text('Asignación de entrega'), findsOneWidget);
    await tester.ensureVisible(find.text('Carlos Mendoza'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carlos Mendoza'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Asignar a Carlos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Asignar'));
    await tester.pumpAndSettle();

    final panel = find.text('Panel de pedidos');
    await tester.scrollUntilVisible(panel, -180, scrollable: vertical);
    await tester.pumpAndSettle();
    expect(panel.hitTestable(), findsOneWidget);
    expect(
      PharmaService.instance.orders
          .firstWhere((order) => order.number == 'PL-2026-0841')
          .status
          .label,
      'Aprobado',
    );

    // La entrega aparece en la pestaña de logística.
    await tester.tap(find.text('Entregas'));
    await tester.pumpAndSettle();
    expect(find.text('Del almacén a la farmacia.'), findsOneWidget);
    await tester.scrollUntilVisible(orderNumber, 180, scrollable: vertical);
    await tester.pumpAndSettle();
    expect(find.text('PL-2026-0841'), findsOneWidget);
    expect(orderNumber.hitTestable(), findsOneWidget);
  });
}
