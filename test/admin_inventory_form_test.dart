import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/models/product.dart';
import 'package:proyecto_final_movil/screens/administrador/admin_inventory_screen.dart';
import 'package:proyecto_final_movil/viewmodels/admin_dashboard_viewmodel.dart';

void main() {
  testWidgets(
    'El formulario cabe en móvil y se cierra con teclado sin errores',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final vm = AdminDashboardViewModel();
      await vm.loadInventory();
      await tester.pumpWidget(
        MaterialApp(home: AdminInventoryScreen(viewModel: vm)),
      );
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byTooltip('Nuevo producto'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(
          find.byType(DropdownButtonFormField<ProductCategory>).first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Reactivos de Inmunología').last);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextFormField).first,
          'Producto de prueba',
        );
        await tester.showKeyboard(find.byType(TextFormField).first);
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox.shrink());
      vm.dispose();
    },
  );
}
