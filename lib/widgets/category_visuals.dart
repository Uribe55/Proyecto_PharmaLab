import 'package:flutter/material.dart';

import '../models/product.dart';
import '../theme/app_theme.dart';

String? categoryImageAsset(String label) {
  final name = label.toLowerCase().trim();
  final String asset;
  if (name.contains('medicamento')) {
    asset = 'categoria_medicamentos';
  } else if (name.contains('insumo')) {
    asset = 'categoria_insumos_medicos';
  } else if (name.contains('higiene') || name.contains('cuidado personal')) {
    asset = 'categoria_higiene_cuidado_personal';
  } else {
    return null;
  }
  return 'assets/images/categories/$asset.png';
}

IconData categoryIcon(ProductCategory category) {
  return switch (category) {
    ProductCategory.reactivosQuimicaSanguinea => Icons.science_outlined,
    ProductCategory.reactivosInmunologia => Icons.coronavirus_outlined,
    ProductCategory.equiposLaboratorio =>
      Icons.precision_manufacturing_outlined,
    ProductCategory.insumosClinicos => Icons.medical_services_outlined,
  };
}

Color categoryTint(ProductCategory category) {
  return switch (category) {
    ProductCategory.reactivosQuimicaSanguinea => AppColors.primary,
    ProductCategory.reactivosInmunologia => AppColors.lavenderInk,
    ProductCategory.equiposLaboratorio => AppColors.approvedText,
    ProductCategory.insumosClinicos => AppColors.peachInk,
  };
}

Color categoryBackground(ProductCategory category) {
  return switch (category) {
    ProductCategory.reactivosQuimicaSanguinea => AppColors.mint,
    ProductCategory.reactivosInmunologia => AppColors.lavender,
    ProductCategory.equiposLaboratorio => AppColors.approvedBackground,
    ProductCategory.insumosClinicos => AppColors.peach,
  };
}
