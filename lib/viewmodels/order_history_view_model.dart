import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/datasources/firestore_order_data_source.dart';
import '../data/repositories/remote_order_repository.dart';
import '../models/order.dart';
import '../services/pharma_service.dart';

class OrderHistoryViewModel extends ChangeNotifier {
  static String queryError(Object failure) {
    if (failure is FirebaseException) {
      switch (failure.code) {
        case 'failed-precondition':
          return 'No se pudieron consultar los pedidos (failed-precondition). '
              'Revisa que el índice de id_cliente y fecha_pedido esté publicado y listo.';
        case 'permission-denied':
        case 'unauthenticated':
          return 'No se pudieron consultar los pedidos (${failure.code}). '
              'Revisa la sesión, la farmacia vinculada y los permisos.';
        case 'unavailable':
        case 'deadline-exceeded':
          return 'No se pudieron actualizar los pedidos por un problema de conexión. Reintenta cuando tengas internet.';
        default:
          return 'No se pudieron consultar los pedidos (${failure.code}). Reintenta la consulta.';
      }
    }
    return 'No se pudieron consultar los pedidos. Reintenta la consulta.';
  }

  static List<PharmacyOrder> selectOrders(
    Iterable<PharmacyOrder> source,
    String filter,
  ) {
    final orders = source
        .where(
          (order) => switch (filter) {
            'all' => true,
            'active' => !order.status.isFinal,
            'history' => order.status.isFinal,
            _ => order.status.name == filter,
          },
        )
        .toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  OrderHistoryViewModel({PharmaService? service, this.repository})
    : _service = service ?? PharmaService.instance {
    _service.addListener(_changed);
    _changed();
  }
  final PharmaService _service;
  RemoteOrderRepository? repository;
  StreamSubscription<List<PharmacyOrder>>? _subscription;
  String? _owner;
  String? _farm;
  int _limit = 50;
  bool _disposed = false;
  int _generation = 0;
  String? _paginationSession;
  bool get canLoadMore =>
      _service.usesFirebase &&
      repository is FirestoreOrderDataSource &&
      orders.length >= _limit;
  void loadMore() {
    if (!canLoadMore || loading) return;
    _limit += 50;
    _owner = null;
    _changed();
  }

  void retry() {
    _owner = null;
    _changed();
  }

  bool loading = false;
  String? error;
  List<PharmacyOrder> orders = [];

  void _changed() {
    if (!_service.usesFirebase) {
      _generation++;
      _subscription?.cancel();
      _subscription = null;
      _owner = null;
      _farm = null;
      loading = false;
      error = null;
      orders = [..._service.orders]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      notifyListeners();
      return;
    }
    final owner = _service.uid;
    final farm = _service.pharmacyId;
    final paginationSession = '$owner:$farm';
    final sameSession = _paginationSession == paginationSession;
    if (!sameSession) {
      _limit = 50;
      _paginationSession = paginationSession;
    }
    if (_owner == owner && _farm == farm) return;
    final generation = ++_generation;
    _subscription?.cancel();
    _owner = owner;
    _farm = farm;
    if (!sameSession) {
      orders = [];
    }
    loading = owner != null;
    error = null;
    if (owner != null && _service.pharmacyId != null) {
      repository ??= FirestoreOrderDataSource();
      final source = repository is FirestoreOrderDataSource
          ? (repository as FirestoreOrderDataSource).watchOwnOrders(
              limit: _limit,
            )
          : repository!.watchOwnOrders();
      _subscription = source.listen(
        (value) {
          if (_disposed ||
              generation != _generation ||
              _owner != owner ||
              _farm != farm) {
            return;
          }
          orders = [...value]
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          loading = false;
          error = null;
          notifyListeners();
        },
        onError: (Object failure, StackTrace stack) {
          if (_disposed ||
              generation != _generation ||
              _owner != owner ||
              _farm != farm) {
            return;
          }
          loading = false;
          debugPrint('Mis pedidos: $failure');
          error = queryError(failure);
          notifyListeners();
        },
      );
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _service.removeListener(_changed);
    _subscription?.cancel();
    super.dispose();
  }
}
