import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/models/product.dart';
import 'package:proyecto_final_movil/widgets/product_image.dart';

void main() {
  for (final name in ['Paracetamol', 'Jeringa']) {
    testWidgets('$name muestra imagen sin dosis en la presentación', (
      tester,
    ) async {
      final product = Product(
        id: name,
        name: name,
        brand: '',
        presentation: 'Caja',
        concentration: '500 mg',
        category: ProductCategory.insumosClinicos,
        price: 10,
        stock: 5,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProductImage(product: product)),
        ),
      );
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Sin foto'), findsNothing);
      final image = tester.widget<Image>(find.byType(Image));
      final provider = image.image as ResizeImage;
      expect(
        (provider.imageProvider as AssetImage).assetName,
        'assets/images/products/${name.toLowerCase()}.png',
      );
    });
  }

  testWidgets('Dosis o formulación incompatibles muestran Sin foto', (
    tester,
  ) async {
    for (final presentation in ['Tabletas de 250 mg', 'Jarabe 500 mg / 5 ml']) {
      final product = Product(
        id: 'PROD001',
        name: 'Paracetamol',
        brand: '',
        presentation: presentation,
        category: ProductCategory.insumosClinicos,
        price: 10,
        stock: 5,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProductImage(product: product)),
        ),
      );
      expect(find.text('Sin foto'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    }
  });
}
