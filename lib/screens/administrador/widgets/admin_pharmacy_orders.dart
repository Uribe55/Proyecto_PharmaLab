import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../data/datasources/firestore_order_reader.dart';
import '../../../data/mappers/firestore_order_mapper.dart';
import '../../../models/admin_pharmacy.dart';
import '../../../models/order.dart';
import '../../../services/firebase_environment.dart';
import '../../../services/pharma_service.dart';
import '../../../widgets/order_list_tile.dart';
import '../../../widgets/order_detail_sheet.dart';

/// Historial dentro de la gestión existente, sin otra pantalla de farmacias.
class AdminPharmacyOrders extends StatefulWidget {
  const AdminPharmacyOrders({super.key, required this.pharmacy});
  final AdminPharmacy pharmacy;
  @override
  State<AdminPharmacyOrders> createState() => _AdminPharmacyOrdersState();
}

class _AdminPharmacyOrdersState extends State<AdminPharmacyOrders> {
  int _limit = 50;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;
  final _service = PharmaService.instance;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    if (!_service.usesFirebase) return;
    _stream = FirebaseEnvironment.firestore
        .collection('pedidos')
        .where('id_cliente', isEqualTo: widget.pharmacy.id)
        .orderBy('fecha_pedido', descending: true)
        .limit(_limit)
        .snapshots(includeMetadataChanges: true);
  }

  Future<void> _open(PharmacyOrder summary) async {
    try {
      final uid = _service.uid;
      final order = !_service.usesFirebase
          ? summary
          : await FirestoreOrderReader(FirebaseEnvironment.firestore).load(
              summary.documentId!,
              ownerUid: widget.pharmacy.userId,
              authorized: (data) =>
                  _service.uid == uid &&
                  _service.role.name == 'administrador' &&
                  _service.currentUser?.active == true &&
                  data['id_cliente'] == widget.pharmacy.id,
            );
      if (!mounted) return;
      await showOrderDetailSheet(context, order: order);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo consultar el detalle del pedido.'),
        ),
      );
    }
  }

  Widget _orders(List<PharmacyOrder> orders) => Column(
    children: [
      if (orders.isEmpty)
        const Text('Esta farmacia no tiene pedidos en la ventana consultada.'),
      for (final order in orders)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OrderListTile(order: order, onTap: () => _open(order)),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: const Text('Historial de pedidos de la farmacia'),
    children: [
      if (!_service.usesFirebase)
        _orders(
          _service.orders
              .where((order) => order.customerId == widget.pharmacy.userId)
              .toList(),
        )
      else
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Column(
                children: [
                  const Text(
                    'No se pudo actualizar el historial de esta farmacia.',
                  ),
                  TextButton(
                    onPressed: () => setState(_subscribe),
                    child: const Text('Reintentar historial'),
                  ),
                ],
              );
            }
            if (!snapshot.hasData) {
              return const LinearProgressIndicator();
            }
            final feed = snapshot.data!;
            final orders = <PharmacyOrder>[];
            var invalid = 0;
            for (final doc in feed.docs) {
              try {
                final data = doc.data();
                if (data['id_cliente'] != widget.pharmacy.id) {
                  throw StateError('Pedido ajeno.');
                }
                final lines =
                    data['lineas'] as List? ??
                    (data['linea'] is Map ? [data['linea']] : []);
                orders.add(
                  FirestoreOrderMapper.fromMaps(
                    documentId: doc.id,
                    ownerUid: widget.pharmacy.userId,
                    data: data,
                    details: lines
                        .map((line) => Map<String, dynamic>.from(line as Map))
                        .toList(),
                    history: const {},
                    fromCache:
                        feed.metadata.isFromCache ||
                        feed.metadata.hasPendingWrites,
                  ),
                );
              } catch (_) {
                invalid++;
              }
            }
            return Column(
              children: [
                if (feed.metadata.isFromCache)
                  const Text(
                    'Información guardada; puede estar desactualizada.',
                  ),
                if (invalid > 0)
                  Text(
                    '$invalid pedidos con datos históricos incompletos. Consulta su registro antes de corregirlos.',
                  ),
                _orders(orders),
                if (feed.docs.length >= _limit)
                  TextButton(
                    onPressed: () => setState(() {
                      _limit += 50;
                      _subscribe();
                    }),
                    child: const Text('Cargar más pedidos'),
                  ),
              ],
            );
          },
        ),
    ],
  );
}
