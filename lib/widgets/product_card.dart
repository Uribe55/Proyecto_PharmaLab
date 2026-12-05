import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/product.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'availability_chip.dart';
import 'product_image.dart';

/// Construye filas bajo demanda y deja que las tarjetas determinen su altura.
class SliverProductGrid extends StatelessWidget {
  const SliverProductGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;
        final minimumWidth = MediaQuery.textScalerOf(context).scale(16) * 10;
        final columns =
            ((constraints.crossAxisExtent + spacing) / (minimumWidth + spacing))
                .floor()
                .clamp(1, constraints.crossAxisExtent >= 680 ? 3 : 2);
        final cardWidth =
            (constraints.crossAxisExtent - spacing * (columns - 1)) / columns;

        // Las filas se construyen bajo demanda. Cada una iguala la altura
        // de sus tarjetas sin recortar nombres o presentaciones largas.
        return SliverList.builder(
          itemCount: (itemCount + columns - 1) ~/ columns,
          itemBuilder: (context, row) {
            final start = row * columns;
            final end = math.min(start + columns, itemCount);
            return Padding(
              padding: EdgeInsets.only(bottom: end < itemCount ? spacing : 0),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var index = start; index < end; index++) ...[
                      if (index > start) const SizedBox(width: spacing),
                      SizedBox(
                        width: cardWidth,
                        child: itemBuilder(context, index),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.onAdd,
    this.inCart = false,
    this.onViewCart,
  });

  final bool inCart;
  final VoidCallback? onViewCart;
  final Product product;
  final VoidCallback onTap;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final actionLabel = inCart ? 'Ver carrito' : 'Añadir al carrito';
    final action = inCart
        ? onViewCart
        : product.isAvailable
        ? onAdd
        : null;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        // El botón queda alineado al borde inferior de la fila.
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            label: 'Ver detalles de ${product.name}',
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ProductImage(product: product, height: 112),
                    const SizedBox(height: 8),
                    AvailabilityChip(product: product),
                    const SizedBox(height: 8),
                    if (product.brand.trim().isNotEmpty)
                      Text(product.brand, style: AppText.meta),
                    ExcludeSemantics(
                      child: Text(product.name, style: AppText.h3),
                    ),
                    const SizedBox(height: 2),
                    Text(product.presentation, style: AppText.muted),
                    const SizedBox(height: 6),
                    Text(formatBs(product.price), style: AppText.price),
                    Text('por ${product.saleUnit}', style: AppText.meta),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: MergeSemantics(
              child: Semantics(
                label: '$actionLabel: ${product.name}',
                child: FilledButton(
                  onPressed: action,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.background,
                    disabledForegroundColor: AppColors.muted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: inCart
                      ? const ExcludeSemantics(
                          child: Text(
                            'Ver carrito',
                            textAlign: TextAlign.center,
                          ),
                        )
                      : const Icon(Icons.add_rounded),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
