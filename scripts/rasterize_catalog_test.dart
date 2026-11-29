// Ejecutar: flutter test scripts/rasterize_catalog_test.dart
// Genera vistas ligeras para evitar rasterizar SVG complejos al desplazarse.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Generar imágenes del catálogo', () async {
    for (final entry in {
      'assets/images/products/paracetamol.svg': 800,
      'assets/images/products/jeringa.svg': 1000,
      'assets/images/categories/categoria_medicamentos.svg': 360,
      'assets/images/categories/categoria_insumos_medicos.svg': 360,
      'assets/images/categories/categoria_higiene_cuidado_personal.svg': 360,
    }.entries) {
      final source = await vg.loadPicture(SvgAssetLoader(entry.key), null);
      final width = entry.value;
      final height = (width * source.size.height / source.size.width).round();
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.scale(width / source.size.width, height / source.size.height);
      canvas.drawPicture(source.picture);
      final picture = recorder.endRecording();
      final image = await picture.toImage(width, height);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(entry.key.replaceAll('.svg', '.png'))
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
      source.picture.dispose();
    }
  });
}
