import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../models/order.dart';
import '../mappers/firestore_order_mapper.dart';
import '../mappers/firestore_product_fields.dart';

/// Lecturas compartidas. Nunca cambia precios, totales ni documentos históricos.
class FirestoreOrderReader {
  FirestoreOrderReader(this.db);
  final FirebaseFirestore db;

  /// ID del pedido vinculado a una entrega. Los documentos históricos usan
  /// distintos alias; `null` significa que la entrega no declara el vínculo.
  static String? deliveryOrderId(Map<String, dynamic>? data) {
    if (data == null) return null;
    final value =
        data['id_pedido'] ??
        data['pedido_id'] ??
        data['pedidoId'] ??
        data['order_id'] ??
        data['pedido'];
    if (value is String) return value;
    if (value is DocumentReference) return value.id;
    return null;
  }

  /// Un listener por fuente; los cambios no vuelven a consultar el pedido.
  /// La entrega se lee por ID autorizado, nunca mediante un listado de empleados.
  Stream<PharmacyOrder> watchClient(
    String id, {
    required String ownerUid,
    required bool Function(Map<String, dynamic>) authorized,
  }) {
    late StreamController<PharmacyOrder> controller;
    DocumentSnapshot<Map<String, dynamic>>? parent, delivery;
    QuerySnapshot<Map<String, dynamic>>? details, history;
    final subscriptions = <StreamSubscription<dynamic>>[];
    StreamSubscription<dynamic>? deliverySubscription;
    String? deliveryId;
    var closed = false, deliveryVersion = 0;
    var deliveryUnavailable = false;
    void error(Object error, StackTrace stack) {
      if (!closed) controller.addError(error, stack);
    }

    void emit() {
      if (closed || parent == null || details == null || history == null) {
        return;
      }
      try {
        final data = parent!.data();
        if (data == null || !authorized(data)) {
          throw StateError('Pedido no disponible para esta cuenta.');
        }
        controller.add(
          FirestoreOrderMapper.fromMaps(
            documentId: id,
            ownerUid: ownerUid,
            data: data,
            details: details!.docs.isNotEmpty
                ? details!.docs.map((doc) => doc.data()).toList()
                : (data['lineas'] as List? ??
                          (data['linea'] is Map ? [data['linea']] : const []))
                      .map((line) => Map<String, dynamic>.from(line as Map))
                      .toList(),
            history: {for (final doc in history!.docs) doc.id: doc.data()},
            deliveryData: delivery?.data(),
            fromCache:
                (deliveryId != null &&
                    delivery == null &&
                    !deliveryUnavailable) ||
                [
                  parent!.metadata,
                  details!.metadata,
                  history!.metadata,
                  if (delivery != null) delivery!.metadata,
                ].any(
                  (metadata) =>
                      metadata.isFromCache || metadata.hasPendingWrites,
                ),
          ),
        );
      } catch (e, stack) {
        error(e, stack);
      }
    }

    final ref = db.doc('pedidos/$id');
    controller = StreamController<PharmacyOrder>(
      onListen: () {
        subscriptions.add(
          ref.snapshots(includeMetadataChanges: true).listen((snapshot) {
            parent = snapshot;
            final data = snapshot.data();
            if (data == null || !authorized(data)) {
              error(
                StateError('Pedido no disponible para esta cuenta.'),
                StackTrace.current,
              );
              return;
            }
            final next = data['id_entrega'] as String?;
            if (next != deliveryId) {
              deliveryId = next;
              delivery = null;
              deliveryUnavailable = false;
              final version = ++deliveryVersion;
              deliverySubscription?.cancel();
              if (next != null) {
                deliverySubscription = db
                    .doc('entregas/$next')
                    .snapshots(includeMetadataChanges: true)
                    .listen(
                      (snapshot) {
                        if (version != deliveryVersion) return;
                        final linked = deliveryOrderId(snapshot.data());
                        if (snapshot.exists && linked != null && linked != id) {
                          error(
                            StateError('Entrega incompatible con el pedido.'),
                            StackTrace.current,
                          );
                          return;
                        }
                        delivery = snapshot;
                        deliveryUnavailable = false;
                        emit();
                      },
                      onError: (Object failure, StackTrace stack) {
                        if (version != deliveryVersion) return;
                        // La entrega es información auxiliar: si no se puede
                        // leer (documento ausente o sin permisos), el pedido
                        // sigue consultable y deja de anunciarse como pendiente.
                        deliveryUnavailable = true;
                        delivery = null;
                        debugPrint('No se pudo leer entregas/$next: $failure');
                        emit();
                      },
                    );
              }
            }
            emit();
          }, onError: error),
        );
        subscriptions.add(
          ref
              .collection('detalle_pedido')
              .snapshots(includeMetadataChanges: true)
              .listen((snapshot) {
                details = snapshot;
                emit();
              }, onError: error),
        );
        subscriptions.add(
          ref
              .collection('historial_estado')
              .snapshots(includeMetadataChanges: true)
              .listen((snapshot) {
                history = snapshot;
                emit();
              }, onError: error),
        );
      },
      onCancel: () async {
        closed = true;
        deliveryVersion++;
        await deliverySubscription?.cancel();
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      },
    );
    return controller.stream;
  }

  Stream<PharmacyOrder> watch(
    String id, {
    required String ownerUid,
    required bool Function(Map<String, dynamic>) authorized,
  }) {
    late StreamController<PharmacyOrder> controller;
    final subscriptions = <StreamSubscription<dynamic>>[];
    var version = 0;
    var cancelled = false;
    Future<void> emit() async {
      final current = ++version;
      try {
        final order = await load(
          id,
          ownerUid: ownerUid,
          authorized: authorized,
        );
        if (!cancelled && current == version) controller.add(order);
      } catch (error, stack) {
        if (!cancelled && current == version) controller.addError(error, stack);
      }
    }

    void onError(Object error, StackTrace stack) {
      if (!cancelled) controller.addError(error, stack);
    }

    final ref = db.collection('pedidos').doc(id);
    controller = StreamController<PharmacyOrder>(
      onListen: () {
        subscriptions.add(
          ref
              .snapshots(includeMetadataChanges: true)
              .listen((_) => emit(), onError: onError),
        );
        for (final name in ['detalle_pedido', 'historial_estado']) {
          subscriptions.add(
            ref
                .collection(name)
                .snapshots()
                .listen((_) => emit(), onError: onError),
          );
        }
      },
      onCancel: () async {
        cancelled = true;
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      },
    );
    return controller.stream;
  }

  Future<PharmacyOrder> load(
    String id, {
    required String ownerUid,
    required bool Function(Map<String, dynamic>) authorized,
    bool server = false,
  }) async {
    final options = GetOptions(
      source: server ? Source.server : Source.serverAndCache,
    );
    final ref = db.collection('pedidos').doc(id);
    final doc = await ref.get(options);
    final data = doc.data();
    if (data == null || !authorized(data)) {
      throw StateError('Pedido no disponible para esta cuenta.');
    }
    final children = await Future.wait([
      ref.collection('detalle_pedido').get(options),
      ref.collection('historial_estado').get(options),
    ]);
    final details = children[0];
    final history = children[1];
    var cached =
        doc.metadata.isFromCache || children.any((s) => s.metadata.isFromCache);
    // Los documentos antiguos contienen referencias, no snapshots de los nombres.
    // Los nombres actuales solo enriquecen la vista; los importes siguen históricos.
    final mapped = Map<String, dynamic>.from(data);
    final lines = details.docs
        .map((d) => Map<String, dynamic>.from(d.data()))
        .toList();
    if (!mapped.containsKey('nombre_farmacia')) {
      final farm = await db
          .collection('farmacia_cliente')
          .doc(data['id_cliente'] as String)
          .get(options);
      cached |= farm.metadata.isFromCache;
      final profile = farm.data() ?? {};
      mapped['nombre_farmacia'] =
          profile['nombre_farmacia'] ?? data['id_cliente'];
      mapped['responsable'] ??= profile['responsable'];
      mapped['telefono'] ??= profile['telefono'];
    }
    if (!mapped.containsKey('entrega') && data['id_direccion'] is String) {
      final address = await db
          .collection('direcciones')
          .doc(data['id_direccion'] as String)
          .get(options);
      cached |= address.metadata.isFromCache;
      mapped['entrega'] = {
        'direccion': address.data()?['direccion'] ?? 'Dirección no disponible',
      };
    }
    for (final line in lines) {
      if (line['nombre'] != null) continue;
      // El cliente no tiene permiso de leer productos históricos inactivos.
      // El ID original es suficiente si ese nombre ya no se puede consultar.
      try {
        final product = await db
            .collection('productos')
            .doc(line['id_producto'] as String)
            .get(options);
        cached |= product.metadata.isFromCache;
        final current = product.data() ?? {};
        line['nombre'] = current['nombre'] ?? line['id_producto'];
        line['presentacion'] ??= current['presentacion'];
        line['unidad_medida'] ??= FirestoreProductFields.unit(current);
      } on FirebaseException catch (error) {
        if (error.code != 'permission-denied' && error.code != 'not-found') {
          rethrow;
        }
      }
    }
    if (!authorized(data)) throw StateError('La sesión cambió.');
    return FirestoreOrderMapper.fromMaps(
      documentId: id,
      ownerUid: ownerUid,
      data: mapped,
      details: lines,
      history: {for (final event in history.docs) event.id: event.data()},
      fromCache: cached,
    );
  }
}
