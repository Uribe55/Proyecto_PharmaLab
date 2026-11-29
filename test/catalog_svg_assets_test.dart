import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/widgets/category_visuals.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Las categorías seleccionan su ilustración por nombre', () {
    expect(
      categoryImageAsset('Medicamentos'),
      endsWith('categoria_medicamentos.png'),
    );
    expect(
      categoryImageAsset('Insumos médicos'),
      endsWith('categoria_insumos_medicos.png'),
    );
    expect(
      categoryImageAsset('Higiene y cuidado personal'),
      endsWith('categoria_higiene_cuidado_personal.png'),
    );
    expect(categoryImageAsset('Equipos de Laboratorio'), isNull);
  });

  for (final asset in [
    'assets/images/products/paracetamol.svg',
    'assets/images/products/jeringa.svg',
    'assets/images/categories/categoria_medicamentos.svg',
    'assets/images/categories/categoria_insumos_medicos.svg',
    'assets/images/categories/categoria_higiene_cuidado_personal.svg',
  ]) {
    test('Flutter puede cargar $asset', () async {
      final picture = await vg.loadPicture(SvgAssetLoader(asset), null);
      expect(picture.size.isEmpty, isFalse);
      picture.picture.dispose();
    });
  }
}
