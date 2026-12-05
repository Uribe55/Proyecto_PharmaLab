import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/models/product.dart';
import 'package:proyecto_final_movil/screens/cliente_farmacia/catalog_screen.dart';
import 'package:proyecto_final_movil/screens/cliente_farmacia/home_screen.dart';
import 'package:proyecto_final_movil/services/pharma_service.dart';
import 'package:proyecto_final_movil/widgets/product_card.dart';
import 'package:proyecto_final_movil/widgets/quantity_stepper.dart';

final product = Product(
  id: 'PROD001',
  name:
      'Paracetamol de liberación prolongada para distribución hospitalaria '
      'con identificación completa de la presentación comercial',
  brand: 'Laboratorio de prueba',
  presentation: 'Caja con 100 tabletas en blísteres de uso hospitalario',
  category: ProductCategory.insumosClinicos,
  unitOfMeasure: 'Caja',
  price: 125,
  stock: 20,
);

void configureViewport(WidgetTester tester, double width, double scale) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

void expectTapTarget(WidgetTester tester, Finder action) {
  final size = tester.getSize(action);
  expect(size.width, greaterThanOrEqualTo(48));
  expect(size.height, greaterThanOrEqualTo(48));
  expect(action.hitTestable(), findsOneWidget);
}

void main() {
  for (final width in [320.0, 360.0, 390.0, 430.0]) {
    for (final scale in [1.0, 1.6, 2.0]) {
      testWidgets('Tarjeta larga a $width px con texto $scale×', (
        tester,
      ) async {
        configureViewport(tester, width, scale);
        var added = 0;
        var opened = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverProductGrid(
                      itemCount: 2,
                      itemBuilder: (_, _) => ProductCard(
                        product: product,
                        onTap: () => opened++,
                        onAdd: () => added++,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        final first = find.byType(ProductCard).first;
        final name = find.descendant(
          of: first,
          matching: find.text(product.name),
        );
        expect(tester.widget<Text>(name).maxLines, isNull);
        expect(find.textContaining('125'), findsWidgets);
        expect(find.text('por caja'), findsWidgets);
        expect(find.text(product.presentation), findsWidgets);
        expect(find.text('Disponible'), findsWidgets);

        final add = find.descendant(
          of: first,
          matching: find.byType(FilledButton),
        );
        await tester.ensureVisible(add);
        await tester.pumpAndSettle();
        expectTapTarget(tester, add);
        final addLabel = find.bySemanticsLabel(
          'Añadir al carrito: ${product.name}',
        );
        expect(addLabel, findsWidgets);
        expect(
          tester
              .getSemantics(addLabel.first)
              .getSemanticsData()
              .hasAction(SemanticsAction.tap),
          isTrue,
        );
        await tester.tap(add);
        await tester.ensureVisible(name);
        await tester.pumpAndSettle();
        final details = find.bySemanticsLabel(
          RegExp('^Ver detalles de ${product.name}'),
        );
        expect(details, findsWidgets);
        expect(
          tester
              .getSemantics(details.first)
              .getSemanticsData()
              .hasAction(SemanticsAction.tap),
          isTrue,
        );
        await tester.tap(name);
        expect(added, 1);
        expect(opened, 1);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Inicio y catálogo a $width px con texto $scale×', (
        tester,
      ) async {
        configureViewport(tester, width, scale);
        final session = PharmaService.instance;
        final client = PharmaService.demoUsers.firstWhere(
          (user) => user.role.name == 'cliente',
        );
        await session.login(
          email: client.email,
          password: PharmaService.demoPassword,
        );
        addTearDown(session.logout);

        for (final screen in [const HomeScreen(), const CatalogScreen()]) {
          await tester.pumpWidget(MaterialApp(home: screen));
          await tester.pumpAndSettle();
          final vertical = find
              .byWidgetPredicate(
                (widget) =>
                    widget is Scrollable &&
                    widget.axisDirection == AxisDirection.down,
              )
              .first;
          final cards = find.byType(ProductCard);
          for (var drag = 0; drag < 10 && cards.evaluate().isEmpty; drag++) {
            await tester.drag(vertical, const Offset(0, -160));
            await tester.pumpAndSettle();
          }
          expect(cards, findsWidgets);
          final button = find.descendant(
            of: find.byType(ProductCard).first,
            matching: find.byType(FilledButton),
          );
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          expectTapTarget(tester, button);
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('Agotado desactiva añadir y Ver carrito conserva su acción', (
    tester,
  ) async {
    final unavailable = product.copyWith(stock: 0);
    var added = 0;
    var viewed = 0;
    Future<void> show({required bool inCart}) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductCard(
            product: unavailable,
            onTap: () {},
            onAdd: () => added++,
            inCart: inCart,
            onViewCart: () => viewed++,
          ),
        ),
      ),
    );

    await show(inCart: false);
    final button = find.byType(FilledButton);
    expect(find.text('Agotado'), findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.tap(button);
    expect(added, 0);

    await show(inCart: true);
    expect(find.text('Ver carrito'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Ver carrito: ${product.name}'),
      findsOneWidget,
    );
    expectTapTarget(tester, button);
    await tester.tap(button);
    expect(viewed, 1);
  });

  testWidgets('Stepper accesible respeta los extremos de stock', (
    tester,
  ) async {
    configureViewport(tester, 320, 2);
    var quantity = 1;
    final changes = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, update) => QuantityStepper(
              editable: true,
              value: quantity,
              max: 2,
              onChanged: (value) => update(() {
                quantity = value;
                changes.add(value);
              }),
            ),
          ),
        ),
      ),
    );
    final increase = find.byTooltip('Aumentar cantidad');
    final decrease = find.byTooltip('Disminuir cantidad');
    expectTapTarget(tester, increase);
    expectTapTarget(tester, decrease);
    expect(find.bySemanticsLabel('Aumentar cantidad'), findsOneWidget);
    expect(find.bySemanticsLabel('Disminuir cantidad'), findsOneWidget);
    await tester.tap(decrease);
    await tester.tap(increase);
    await tester.pumpAndSettle();
    await tester.tap(increase);
    await tester.tap(decrease);
    await tester.pumpAndSettle();
    expect(changes, [2, 1]);
    expect(tester.takeException(), isNull);
  });
}
