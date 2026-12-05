import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import 'pharma_service.dart';
import 'sync_service.dart';

/// Vigila la conectividad del dispositivo y avisa a [SyncService].
///
/// Es independiente del interruptor manual «Modo sin conexión»: aunque el
/// usuario lo desactive, una red caída mantiene las acciones en la cola.
class ConnectivityMonitor {
  ConnectivityMonitor({Connectivity? connectivity, SyncService? sync})
    : _connectivity = connectivity ?? Connectivity(),
      _sync = sync ?? SyncService.instance;

  final Connectivity _connectivity;
  final SyncService _sync;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  /// Consulta el estado inicial y queda escuchando los cambios.
  Future<void> start() async {
    await _apply(await _connectivity.checkConnectivity());
    _subscription ??= _connectivity.onConnectivityChanged.listen(_apply);
  }

  Future<void> _apply(List<ConnectivityResult> results) async {
    final online = results.any((result) => result != ConnectivityResult.none);
    // Al recuperar red, primero se revalida identidad, rol y estado. Solo
    // después SyncService puede reproducir la cola. Si la validación falla,
    // la cola permanece intacta.
    final session = PharmaService.instance;
    if (online && session.isLoggedIn && session.needsRevalidation) {
      await session.revalidateSession();
    }
    _sync.setNetworkAvailable(online);
  }

  void dispose() {
    unawaited(_subscription?.cancel());
    _subscription = null;
  }
}
