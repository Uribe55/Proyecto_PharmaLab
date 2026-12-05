import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/models/product.dart';
import 'package:proyecto_final_movil/widgets/product_image.dart';

void main() {
  Product sample({
    String name = 'Paracetamol',
    String brand = 'Otra marca',
    String presentation = 'Blíster de 10 tabletas',
    String concentration = '500 mg',
    int units = 10,
  }) => Product(
    id: 'PROD-PRUEBA',
    name: name,
    brand: brand,
    presentation: presentation,
    concentration: concentration,
    unitsPerPackage: units,
    category: ProductCategory.insumosClinicos,
    price: 15,
    stock: 10,
  );

  testWidgets(
    'Una foto disponible vuelve a mostrarse como referencial si el envase difiere',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProductImage(product: sample())),
        ),
      );
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Imagen referencial'), findsOneWidget);
      expect(find.text('Sin foto'), findsNothing);
      final provider =
          tester.widget<Image>(find.byType(Image)).image as ResizeImage;
      expect(
        (provider.imageProvider as AssetImage).assetName,
        'assets/images/products/paracetamol.png',
      );
    },
  );

  testWidgets('No se utiliza una caja de tabletas como foto de jarabe', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductImage(
            product: sample(presentation: 'Jarabe 500 mg / 5 ml'),
          ),
        ),
      ),
    );
    expect(find.text('Sin foto'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('No se muestra una dosis equivocada de paracetamol', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductImage(product: sample(concentration: '250 mg')),
        ),
      ),
    );
    expect(find.text('Sin foto'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
