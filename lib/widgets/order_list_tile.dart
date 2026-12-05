import 'package:flutter/material.dart';

import '../models/order.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'status_chip.dart';

/// Resumen de pedidos para listados internos.
class OrderListTile extends StatelessWidget {
  const OrderListTile({
    super.key,
    required this.order,
    this.showTotal = true,
    this.caption,
    this.trailing,
    this.onTap,
  });

  final PharmacyOrder order;
  final bool showTotal;
  final String? caption;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final date = order.createdAtKnown
        ? formatOrderDate(order.createdAt)
        : 'Fecha no disponible';
    final lines = order.items.length;
    final summary = lines == 0
        ? 'Detalle de productos no disponible'
        : '$lines ${lines == 1 ? 'producto' : 'productos'} · ${order.totalUnits} u.';

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(order.number, style: AppText.h3),
                  StatusChip(status: order.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                order.pharmacyName.trim().isEmpty
                    ? 'Farmacia no registrada'
                    : order.pharmacyName,
                style: AppText.label,
              ),
              Text(date, style: AppText.meta),
              if (caption != null && caption != date)
                Text(caption!, style: AppText.meta),
              const Divider(height: 20),
              Text(summary, style: AppText.muted),
              if (showTotal)
                Text(
                  order.recordedTotal != null || lines > 0
                      ? formatBs(order.total)
                      : 'Importe no disponible',
                  style: AppText.price,
                ),
              if (trailing != null) ...[
                const SizedBox(height: 8),
                trailing!,
              ] else if (onTap != null) ...[
                const SizedBox(height: 6),
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text('Ver pedido', style: AppText.label)),
                    Icon(Icons.chevron_right_rounded, color: AppColors.ink),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
