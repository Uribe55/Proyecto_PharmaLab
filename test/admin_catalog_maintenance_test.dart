import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/screens/administrador/admin_catalog_maintenance_screen.dart';

// Doble de datos exclusivo de la prueba de interfaz, sin acceder al SDK nativo.
// ignore: subtype_of_sealed_class
class _Document implements QueryDocumentSnapshot<Map<String, dynamic>> {
  _Document(this.id, this.value);
  @override
  final String id;
  final Map<String, dynamic> value;
  @override
  Map<String, dynamic> data() => value;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Snapshot implements QuerySnapshot<Map<String, dynamic>> {
  _Snapshot(this.docs);
  @override
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'Mantenimiento cabe en movil y permite cancelar con teclado y volver a abrir',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final controllers = {
        for (final key in ['productos', 'categorias', 'lotes_productos'])
          key:
              StreamController<QuerySnapshot<Map<String, dynamic>>>.broadcast(),
      };
      await tester.pumpWidget(
        MaterialApp(
          home: AdminCatalogMaintenanceScreen(
            collectionStreams: {
              for (final e in controllers.entries) e.key: e.value.stream,
            },
          ),
        ),
      );
      controllers['productos']!.add(_Snapshot([]));
      await tester.pumpAndSettle();
      expect(find.text('Sin resultados.'), findsOneWidget);
      // El snapshot llega antes de abrir la pestaña: un broadcast no lo repite.
      controllers['categorias']!.add(
        _Snapshot([
          _Document('CAT001', {'nombre': 'Reactivos', 'estado': true}),
        ]),
      );
      await tester.pumpAndSettle();
      final categoryTab = find.widgetWithText(ChoiceChip, 'Categorías');
      await tester.ensureVisible(categoryTab);
      await tester.tap(categoryTab);
      await tester.pumpAndSettle();
      expect(find.text('Reactivos'), findsOneWidget);
      for (var i = 0; i < 2; i++) {
        await tester.ensureVisible(find.text('Editar'));
        await tester.tap(find.text('Editar'));
        await tester.pumpAndSettle();
        await tester.showKeyboard(find.byType(TextFormField).first);
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      for (final c in controllers.values) {
        await c.close();
      }
    },
  );
}
