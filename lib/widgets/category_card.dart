import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/product.dart';
import '../theme/app_theme.dart';
import 'category_visuals.dart';

class CategoryCard extends StatelessWidget {
  const CategoryCard({
    super.key,
    required this.category,
    required this.onTap,
    this.labelOverride,
  });

  final ProductCategory category;
  final VoidCallback onTap;
  final String? labelOverride;

  @override
  Widget build(BuildContext context) {
    final tint = categoryTint(category);
    final image = categoryImageAsset(labelOverride ?? category.label);
    final illustration = switch (category) {
      ProductCategory.reactivosQuimicaSanguinea => 'reactivo',
      ProductCategory.reactivosInmunologia => 'inmunologia',
      ProductCategory.equiposLaboratorio => 'microscopio',
      ProductCategory.insumosClinicos => 'insumos',
    };

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: image == null ? 44 : 88,
                height: 44,
                decoration: BoxDecoration(
                  color: categoryBackground(category),
                  borderRadius: BorderRadius.circular(13),
                ),
                clipBehavior: Clip.antiAlias,
                child: image == null
                    ? Padding(
                        padding: const EdgeInsets.all(6),
                        child: SvgPicture.asset(
                          'assets/images/products/$illustration.svg',
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) => Icon(
                            categoryIcon(category),
                            size: 23,
                            color: tint,
                          ),
                        ),
                      )
                    : Image.asset(
                        image,
                        cacheWidth: 264,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
              ),
              const SizedBox(height: 9),
              Text(
                labelOverride ?? category.label,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
