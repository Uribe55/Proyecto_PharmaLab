import 'package:flutter/material.dart';

import '../../services/pharma_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_header.dart';
import '../../widgets/order_lifecycle_panel.dart';
import '../../widgets/empty_state.dart';

class OrderOperationsScreen extends StatelessWidget {
  const OrderOperationsScreen({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: PharmaService.instance,
    builder: (context, _) {
      final service = PharmaService.instance;
      return Scaffold(
        appBar: const AppPageAppBar(title: 'Cancelaciones e incidencias'),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '${service.orders.where((o) => o.pendingCancellation != null).length} solicitudes pendientes · ${service.orders.fold(0, (sum, o) => sum + o.incidents.length)} incidencias',
              style: AppText.label,
            ),
            if (service.orders.isEmpty)
              EmptyState(
                icon: Icons.rule_outlined,
                title: service.usesFirebase
                    ? 'Consulta de operaciones no disponible'
                    : 'Sin pedidos para revisar',
                description: service.usesFirebase
                    ? 'Esta vista aún no consulta cancelaciones e incidencias de pedidos reales.'
                    : 'Las solicitudes e incidencias aparecerán junto a sus pedidos de demostración.',
              ),
            if (service.usesFirebase && service.orders.isNotEmpty)
              const Text(
                'Esta vista muestra pedidos de demostración.',
                style: AppText.muted,
              ),
            for (final order in service.orders)
              ExpansionTile(
                title: Text(order.number),
                subtitle: Text('${order.pharmacyName} · ${order.status.label}'),
                children: [OrderLifecyclePanel(order: order)],
              ),
          ],
        ),
      );
    },
  );
}
