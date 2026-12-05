import 'package:flutter/material.dart';

import '../models/product.dart';
import '../theme/app_theme.dart';

/// Fotografía local para los productos que tienen una imagen disponible.
class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.product, this.height = 96});

  final Product product;
  final double height;

  @override
  Widget build(BuildContext context) {
    final photo = _photoChoice(product);
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: photo == null
            ? _missingPhoto
            : Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/products/${photo.file}.png',
                    cacheWidth:
                        (height * MediaQuery.devicePixelRatioOf(context))
                            .round()
                            .clamp(1, 1000),
                    excludeFromSemantics: true,
                    fit: BoxFit.contain,
                    // Ante un error de asset, mostrar el problema en la consola
                    // en lugar de ocultarlo silenciosamente.
                    errorBuilder: (_, error, _) {
                      debugPrint(
                        'Error al cargar imagen ${photo.file}.png: $error',
                      );
                      return _missingPhoto;
                    },
                  ),
                  if (photo.referential)
                    Positioned(
                      left: 3,
                      right: 3,
                      bottom: 2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.93),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Imagen referencial',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 10, color: AppColors.ink),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  static const _missingPhoto = Center(
    child: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: [
        Icon(Icons.image_not_supported_outlined, color: AppColors.muted),
        Text('Sin foto', textAlign: TextAlign.center, style: AppText.meta),
      ],
    ),
  );
}

/// Solo cambia la PRESENTACIÓN de la fotografía: nunca el producto, precio
/// o inventario. Una fotografía con envase distinto se marca como referencial.
/// Un medicamento de otra dosis o formulación líquida no recibe foto incorrecta.
typedef _ProductPhoto = ({String file, bool referential});

_ProductPhoto? _photoChoice(Product product) {
  final name = product.name.toLowerCase();
  return switch (name) {
    _ when name.contains('salbutamol') => _salbutamolPhoto(product),
    _ when name.contains('ibuprofeno') => _tabletPhoto(
      product,
      'ibuprofeno',
      400,
      100,
      const ['ifa', 'prodexa'],
    ),
    _ when name.contains('loratadina') => _tabletPhoto(
      product,
      'loratadina',
      10,
      30,
      const ['laboratorio chile', 'lch'],
    ),
    _ when name.contains('paracetamol') => _tabletPhoto(
      product,
      'paracetamol',
      500,
      500,
      const [],
    ),
    _ when name.contains('gel') && name.contains('antibacterial') => (
      file: 'gel',
      referential: false,
    ),
    _ when name.contains('jabón') || name.contains('jabon') => (
      file: 'jabon',
      referential: false,
    ),
    _ when name.contains('centrífuga') || name.contains('centrifuga') => (
      file: 'centrifuga',
      referential: false,
    ),
    _ when name.contains('ecógrafo') || name.contains('ecografo') => (
      file: 'equipo',
      referential: false,
    ),
    _
        when name.contains('guante') &&
            (name.contains('nitrilo') ||
                product.material.toLowerCase().contains('nitrilo')) =>
      (file: 'guantes', referential: false),
    _ when name.contains('mascarilla') => (
      file: 'mascarilla',
      referential: false,
    ),
    _ when RegExp(r'\bbatas?\b').hasMatch(name) => (
      file: 'batas',
      referential: false,
    ),
    _ when name.contains('gasa') => (file: 'gasa', referential: false),
    _ when name.contains('jeringa') => (file: 'jeringa', referential: false),
    _ => null,
  };
}

_ProductPhoto? _tabletPhoto(
  Product product,
  String photo,
  int dose,
  int packSize,
  List<String> brands,
) {
  final description =
      '${product.name} ${product.presentation} ${product.concentration}'
          .toLowerCase();

  // Una caja de comprimidos no puede representar jarabe, gotas o inyectable.
  if (RegExp(r'jarabe|suspensi[oó]n|gotas|inyectable|c[aá]psula|mg\s*/')
      .hasMatch(description)) {
    return null;
  }

  // Si la dosis conocida es diferente, no presentar un envase equivocado.
  final doses = RegExp(r'(\d+(?:[.,]\d+)?)\s*mg\b')
      .allMatches(description)
      .toList();
  if (doses.any((match) => match.group(1) != '$dose')) return null;

  final brand = product.brand.trim().toLowerCase();
  final brandMatches = brands.isEmpty
      ? brand.isEmpty
      : brand.isEmpty || brands.contains(brand);

  final packs = RegExp(r'(\d+)\s*(?:tabletas|comprimidos|unidades)\b')
      .allMatches(description)
      .toList();
  final knownPackMatches =
      product.unitsPerPackage > 0 && product.unitsPerPackage == packSize;
  final declaredPackMatches =
      packs.isEmpty || packs.every((m) => m.group(1) == '$packSize');

  // Si la dosis corresponde pero la marca o el envase difieren, recuperar la
  // imagen existente señalando expresamente su carácter referencial.
  final referential =
      doses.isEmpty ||
      !brandMatches ||
      !knownPackMatches ||
      !declaredPackMatches;
  return (file: photo, referential: referential);
}

/// Fotografía del aerosol SAE de 100 mcg por dosis, 200 dosis.
/// Mostrarla como referencial para otras marcas, como Ventolin.
_ProductPhoto? _salbutamolPhoto(Product product) {
  final description =
      '${product.name} ${product.presentation} ${product.concentration}'
          .toLowerCase();

  // Solo asociar el envase a un inhalador/aerosol explícito.
  // Por ejemplo, "Inhalador de 200 dosis" sí es compatible.
  final inhalador = RegExp(
    r'inhalador|aerosol|spray|inhalaci[oó]n|dosificador|puff',
  ).hasMatch(description);
  if (!inhalador) return null;

  // No mostrar aerosoles para otras formulaciones.
  if (RegExp(
    r'jarabe|nebuliz|gotas|tabletas?|comprimidos?|'
    r'c[aá]psulas?|inyectable|ampollas?|'
    r'suspensi[oó]n|soluci[oó]n oral',
  ).hasMatch(description)) {
    return null;
  }

  // Si se declara otra dosis en microgramos, no usar esta fotografía.
  final mcg = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:mcg|µg|μg|microgramos?)\b')
      .allMatches(description);
  for (final match in mcg) {
    final value = double.tryParse(match.group(1)!.replaceAll(',', '.'));
    if (value == null || (value - 100).abs() > 0.001) return null;
  }

  // 0,1 mg/dosis equivale a 100 mcg/dosis.
  final mg = RegExp(r'(\d+(?:[.,]\d+)?)\s*mg\b').allMatches(description);
  for (final match in mg) {
    final value = double.tryParse(match.group(1)!.replaceAll(',', '.'));
    if (value == null || (value - 0.1).abs() > 0.00001) return null;
  }

  return (file: 'salbutamol', referential: true);
}
