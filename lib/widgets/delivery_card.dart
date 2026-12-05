import 'package:flutter/material.dart';

import '../data/repositories/logistics_repository.dart';
import '../models/order.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Resumen operativo compartido, con los datos secundarios en un modal.
class DeliveryCard extends StatelessWidget {
  const DeliveryCard({
    super.key,
    required this.delivery,
    this.actions = const [],
    this.onTap,
    this.showDriver = false,
    this.amount,
    this.caption,
    this.pending,
  });

  final DeliveryRecord delivery;
  final List<Widget> actions;
  final VoidCallback? onTap;
  final bool showDriver;
  final double? amount;
  final String? caption;

  /// Evento local pendiente o conflicto de sincronización.
  final PendingDelivery? pending;

  String get _deliveryNumber =>
      _text(delivery.data['numero_comercial']) ??
      _text(delivery.id) ??
      'No disponible';

  String get _orderNumber =>
      _text(delivery.data['pedido_numero']) ??
      _text(delivery.data['id_pedido']) ??
      _text(delivery.data['pedido_id']) ??
      'No disponible';

  String get _statusLabel => switch (delivery.state) {
    'asignada' => 'Asignada',
    'aprobado' => 'Por asignar',
    'en_ruta' || 'enruta' => 'En ruta',
    'entregado' => 'Entregada',
    'fallida' || 'entrega_fallida' => 'Fallida',
    'reprogramado' || 'reprogramada' => 'Reprogramada',
    'cancelado' || 'cancelada' => 'Cancelada',
    '' => 'Estado no registrado',
    _ => 'Estado sin reconocer',
  };

  @override
  Widget build(BuildContext context) {
    final data = delivery.data;
    final (color, background) = switch (delivery.state) {
      'entregado' => (AppColors.successText, AppColors.successBackground),
      'fallida' ||
      'entrega_fallida' ||
      'cancelado' ||
      'cancelada' => (AppColors.danger, AppColors.dangerBackground),
      _ => (AppColors.primaryDark, AppColors.mint),
    };

    final assignedAt = delivery.assignedAt;
    final completedAt = delivery.completedAt;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Entrega $_deliveryNumber', style: AppText.h3),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: background,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Text(
                            _statusLabel,
                            style: AppText.label.copyWith(color: color),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    children: [
                      const Text('Pedido', style: AppText.meta),
                      Text(_orderNumber, style: AppText.meta),
                    ],
                  ),
                  const Divider(height: 22),
                  Text(
                    _text(data['farmacia']) ?? 'Farmacia no registrada',
                    style: AppText.label,
                  ),
                  const SizedBox(height: 6),
                  _DeliveryInfo(
                    icon: Icons.location_on_outlined,
                    text: _text(data['direccion']) ?? 'Dirección no registrada',
                  ),
                  if (_text(data['telefono']) case final phone?)
                    _DeliveryInfo(icon: Icons.phone_outlined, text: phone),
                  if (showDriver)
                    _DeliveryInfo(
                      icon: Icons.person_outline,
                      text:
                          _text(data['repartidor_nombre']) ??
                          _text(data['id_repartidor']) ??
                          'Sin repartidor asignado',
                    ),
                  _DeliveryInfo(
                    icon: Icons.event_outlined,
                    text: assignedAt == null
                        ? 'Fecha de asignación no disponible'
                        : 'Asignación: ${formatOrderDate(assignedAt)}',
                  ),
                  if (delivery.delivered)
                    _DeliveryInfo(
                      icon: Icons.check_circle_outline,
                      text: completedAt == null
                          ? 'Fecha de entrega no disponible'
                          : 'Entrega: ${formatOrderDate(completedAt)}',
                    ),
                  if (caption != null) Text(caption!, style: AppText.meta),
                  if (amount != null)
                    Text(formatBs(amount!), style: AppText.price),
                  if (data['from_cache'] == true)
                    const Text(
                      'Información guardada · esperando confirmación del servidor',
                      style: AppText.meta,
                    ),
                ],
              ),
            ),
            if (pending != null) ...[
              const SizedBox(height: 8),
              _PendingStatus(pending: pending!),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton(
                  onPressed: onTap ?? () => _openDetails(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  child: const Text('Ver detalle'),
                ),
                ...actions,
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openDetails(BuildContext context) {
    final data = delivery.data;
    final products = _lines(data['productos']);
    final historical = _lines(data['detalles_historicos']);
    final singleProduct = _text(data['producto_nombre']);
    final singleQuantity = _text(data['cantidad']);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(20),
          children: [
            Text('Entrega $_deliveryNumber', style: AppText.h2),
            Text('Pedido $_orderNumber', style: AppText.meta),
            for (final entry in const {
              'contacto': 'Contacto',
              'referencia': 'Referencia',
              'motivo': 'Motivo de incidencia',
              'observacion': 'Observación',
            }.entries)
              if (_text(data[entry.key]) case final value?)
                _DetailField(label: entry.value, value: value),
            const Divider(height: 24),
            const Text('Productos', style: AppText.h3),
            if (products.isEmpty)
              _DetailField(
                label: singleProduct ?? 'Producto no disponible',
                value: singleQuantity == null
                    ? 'Cantidad no registrada'
                    : 'Cantidad: $singleQuantity',
              ),
            for (final line in products)
              _DetailField(
                label: _text(line['nombre']) ?? 'Producto no disponible',
                value: [
                  ?_text(line['presentacion']),
                  if (_text(line['cantidad']) case final quantity?)
                    'Cantidad: $quantity${_unit(line)}'
                  else
                    'Cantidad no registrada',
                ].join('\n'),
              ),
            if (historical.isNotEmpty) ...[
              const Divider(height: 24),
              const Text('Registro de cantidades', style: AppText.h3),
              for (final (index, line) in historical.indexed)
                _DetailField(
                  label: 'Línea ${index + 1}',
                  value:
                      'Programadas: ${_text(line['cantidad_programada']) ?? 'no registradas'}\n'
                      'Entregadas: ${_text(line['cantidad_entregada']) ?? 'no registradas'}',
                ),
            ] else if (delivery.delivered)
              const _DetailField(
                label: 'Registro histórico',
                value: 'No hay un registro de cantidades de la entrega.',
              ),
          ],
        ),
      ),
    );
  }

  static String? _text(Object? value) {
    final text = switch (value) {
      String value => value.trim(),
      num value => value.toString(),
      _ => '',
    };
    return text.isEmpty || text.toLowerCase() == 'null' ? null : text;
  }

  static Iterable<Map> _lines(Object? value) =>
      value is List ? value.whereType<Map>() : const [];

  static String _unit(Map line) {
    final unit = _text(line['unidad_medida']);
    return unit == null ? '' : ' $unit';
  }
}

class _DetailField extends StatelessWidget {
  const _DetailField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label),
        Text(value, style: AppText.muted),
      ],
    ),
  );
}

class _PendingStatus extends StatelessWidget {
  const _PendingStatus({required this.pending});
  final PendingDelivery pending;

  @override
  Widget build(BuildContext context) {
    final conflict = pending.conflict;
    final error = pending.lastError;
    final failed = conflict != null;
    final color = failed ? AppColors.danger : AppColors.pendingText;
    final background = failed
        ? AppColors.dangerBackground
        : AppColors.pendingBackground;
    final title = failed
        ? 'Conflicto de sincronización'
        : error != null
        ? 'Reintento pendiente'
        : 'Pendiente de sincronizar';
    final detail = failed
        ? conflict
        : error ??
              'Guardada en el teléfono. Se enviará al recuperar la conexión.';
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            failed ? Icons.error_outline : Icons.schedule_send_outlined,
            size: 17,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: TextStyle(fontSize: 10.5, height: 1.35, color: color),
                ),
                if (pending.attempts > 0)
                  Text(
                    'Intentos: ${pending.attempts}',
                    style: TextStyle(fontSize: 10, color: color),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeliveryInfo extends StatelessWidget {
  const _DeliveryInfo({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.muted),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: AppText.meta)),
      ],
    ),
  );
}

class OrderDeliveryCard extends StatelessWidget {
  const OrderDeliveryCard({
    super.key,
    required this.order,
    this.showTotal = true,
    this.caption,
    this.onTap,
  });
  final PharmacyOrder order;
  final bool showTotal;
  final String? caption;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => DeliveryCard(
    delivery: DeliveryRecord(order.deliveryId ?? '', {
      'pedido_numero': order.number,
      'farmacia': order.pharmacyName,
      'direccion': order.address,
      'telefono': order.contactPhone,
      'repartidor_nombre': order.driverName,
      'estado': order.status == OrderStatus.enRuta
          ? 'en_ruta'
          : order.status.name,
      'fecha_creacion': order.assignedAt,
      'fecha_estado': order.deliveredAt,
      'productos': [
        for (final line in order.items)
          {
            'nombre': line.name,
            'presentacion': line.presentation,
            'cantidad': line.quantity,
            'unidad_medida': line.saleUnit,
          },
      ],
    }),
    amount: showTotal && (order.recordedTotal != null || order.items.isNotEmpty)
        ? order.total
        : null,
    caption: caption,
    showDriver: showTotal,
    onTap: onTap,
  );
}
