import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/datasources/firestore_logistics_data_source.dart';
import '../data/datasources/offline_action_store.dart';
import '../data/repositories/logistics_repository.dart';
import '../domain/order_policy.dart';
import '../models/order.dart';
import '../models/order_lifecycle.dart';
import 'firebase_environment.dart';
import 'pharma_service.dart';

/// Evento local vinculado al actor y al intento que lo originó.
class PendingDelivery {
  PendingDelivery({
    required this.id,
    required this.orderNumber,
    required this.action,
    required this.registeredAt,
    required this.actorId,
    required this.attemptId,
    this.deliveryId,
    this.remoteState,
    this.schemaVersion,
    this.reason,
    this.note = '',
  });
  final String id, orderNumber, actorId;
  final String? attemptId, reason;
  final OrderAction action;
  final DateTime registeredAt;
  final String note;

  /// Identificadores remotos: solo se usan cuando la cola viene de Firestore.
  final String? deliveryId;
  final String? remoteState;
  final String? schemaVersion;

  String? conflict;
  String? lastError;
  int attempts = 0;

  bool get delivered => action == OrderAction.deliver;
  bool get isRemote => deliveryId != null;
}

/// Resultado de reproducir una acción guardada.
enum SyncActionStatus { applied, conflict, retry }

class SyncActionResult {
  const SyncActionResult(this.status, [this.message]);
  const SyncActionResult.applied() : this(SyncActionStatus.applied);
  const SyncActionResult.conflict(String message)
    : this(SyncActionStatus.conflict, message);
  const SyncActionResult.retry(String message)
    : this(SyncActionStatus.retry, message);

  final SyncActionStatus status;
  final String? message;
}

typedef SyncActionRunner = Future<SyncActionResult> Function(
  PendingDelivery action,
);

/// Cola de entregas sin conexión.
///
/// Sin almacén adjunto conserva el comportamiento de demostración en memoria.
/// Con [attachDurable] persiste por UID, sobrevive al cierre del proceso y
/// reproduce las acciones contra Firestore al recuperar la conexión.
class SyncService extends ChangeNotifier {
  SyncService({PharmaService? service, DateTime Function()? clock})
    : _service = service ?? PharmaService.instance,
      _clock = clock ?? DateTime.now {
    _service.addListener(_onSessionChanged);
    _onSessionChanged();
  }
  static final SyncService instance = SyncService();
  final PharmaService _service;
  final DateTime Function() _clock;
  bool _manualOffline = false;
  bool _networkDown = false;
  int _sequence = 0;
  final List<PendingDelivery> _queue = [];
  OfflineActionStore? _store;
  SyncActionRunner? _runner;
  Future<bool> Function()? _sessionValidator;
  String? _loadedUid;
  Future<void> _writeChain = Future<void>.value();
  String? lastError;
  bool get isOffline => _manualOffline || _networkDown;
  bool get manualOffline => _manualOffline;
  bool get isDurable => _store != null && _runner != null;

  /// Espera a que terminen las escrituras pendientes (útil en pruebas).
  Future<void> flush() => _writeChain;

  void _enqueueWrite(Future<void> Function() write) {
    _writeChain = _writeChain.then((_) async {
      try {
        await write();
      } catch (error) {
        debugPrint('No se pudo escribir la cola offline: ${error.runtimeType}');
      }
    });
  }

  bool get hasConflicts => pending.any((item) => item.conflict != null);
  List<PendingDelivery> get pending => List.unmodifiable(
    _queue.where((item) => item.actorId == _service.currentUser?.id),
  );
  int get pendingCount => pending.length;
  bool isQueued(String orderNumber) => pendingFor(orderNumber) != null;
  PendingDelivery? pendingFor(String orderNumber) {
    for (final item in pending) {
      if (item.orderNumber == orderNumber) return item;
    }
    return null;
  }

  /// Adjunta el almacén durable y el ejecutor remoto. Se llama solo en los
  /// puntos de entrada reales para que las pruebas sigan sin tocar disco.
  void attachDurable({
    required OfflineActionStore store,
    required SyncActionRunner runner,
    Future<bool> Function()? sessionValidator,
  }) {
    _store = store;
    _runner = runner;
    _sessionValidator = sessionValidator;
    unawaited(loadDurable());
  }

  /// Registra la revalidación de identidad/rol/estado antes de escribir.
  void attachSessionValidator(Future<bool> Function() validator) {
    _sessionValidator = validator;
  }

  void setOffline(bool value) {
    if (_manualOffline == value) return;
    _manualOffline = value;
    notifyListeners();
  }

  /// La conectividad del dispositivo es independiente del interruptor manual.
  void setNetworkAvailable(bool online) {
    final down = !online;
    if (_networkDown == down) return;
    _networkDown = down;
    notifyListeners();
    if (!down && isDurable && _manualOffline == false) unawaited(sync());
  }

  void _onSessionChanged() {
    final uid = _service.currentUser?.id;
    if (uid == _loadedUid) return;
    _loadedUid = uid;
    if (_store == null) return;
    unawaited(loadDurable());
  }

  /// Carga la cola persistida del UID en sesión.
  Future<void> loadDurable() async {
    final store = _store;
    final uid = _service.currentUser?.id;
    if (store == null || uid == null) return;
    try {
      final rows = await store.read(uid);
      if (_service.currentUser?.id != uid) return;
      _queue.removeWhere((item) => item.actorId == uid);
      _queue.addAll(rows.map(_fromRecord));
      notifyListeners();
    } catch (error) {
      debugPrint('No se pudo leer la cola offline: ${error.runtimeType}');
    }
  }

  bool queueDelivery(
    PharmacyOrder order, {
    required bool delivered,
    String? reason,
    String note = '',
  }) => queueAction(
    order,
    delivered ? OrderAction.deliver : OrderAction.fail,
    reason: reason,
    note: note,
  );

  bool queueAction(
    PharmacyOrder order,
    OrderAction action, {
    String? reason,
    String note = '',
  }) {
    lastError = null;
    final remote = _service.usesFirebase;
    if (remote && _runner == null) {
      lastError = 'El registro remoto todavía no está habilitado.';
    } else if (!{
      OrderAction.deliver,
      OrderAction.fail,
      OrderAction.incident,
    }.contains(action)) {
      lastError = 'Esta acción no se puede guardar sin conexión.';
    } else {
      lastError = OrderPolicy.rejection(order, _service.currentUser, action);
    }
    if (lastError == null &&
        action != OrderAction.deliver &&
        (reason ?? '').trim().isEmpty) {
      lastError = 'Indica un motivo.';
    }
    if (lastError == null && isQueued(order.number)) {
      lastError = 'Ya existe un evento pendiente para este pedido. Sincroniza o descártalo primero.';
    }
    if (lastError != null) {
      notifyListeners();
      return false;
    }
    final now = _clock();
    final action2 = PendingDelivery(
      id: _newId(now),
      orderNumber: order.number,
      action: action,
      registeredAt: now,
      actorId: _service.currentUser!.id,
      attemptId: order.currentAttempt?.id,
      reason: reason,
      note: note,
    );
    _queue.add(action2);
    _enqueueWrite(() => _persist(action2));
    notifyListeners();
    return true;
  }

  /// Guarda una transición del módulo remoto de entregas.
  bool queueRemote(
    DeliveryRecord delivery,
    String state, {
    String reason = '',
    String note = '',
  }) {
    lastError = null;
    if (!_service.usesFirebase || _runner == null) {
      lastError = 'El registro remoto todavía no está habilitado.';
      notifyListeners();
      return false;
    }
    if (!['en_ruta', 'entregado', 'fallida'].contains(state)) {
      lastError = 'Transición no permitida.';
      notifyListeners();
      return false;
    }
    if (state == 'fallida' && reason.trim().isEmpty) {
      lastError = 'Indica un motivo.';
      notifyListeners();
      return false;
    }
    final orderNumber =
        (delivery.data['pedido_numero'] ??
                delivery.data['id_pedido'] ??
                delivery.id)
            .toString();
    if (isQueued(orderNumber)) {
      lastError = 'Ya existe un evento pendiente para esta entrega. Sincroniza o descártalo primero.';
      notifyListeners();
      return false;
    }
    final now = _clock();
    final action = PendingDelivery(
      id: _newId(now),
      orderNumber: orderNumber,
      action: _actionFor(state),
      registeredAt: now,
      actorId: _service.currentUser!.id,
      attemptId: null,
      reason: reason,
      note: note,
      deliveryId: delivery.id,
      remoteState: state,
      schemaVersion: (delivery.data['schema_version'] ?? '').toString(),
    );
    _queue.add(action);
    _enqueueWrite(() => _persist(action));
    notifyListeners();
    return true;
  }

  void discard(String orderNumber) {
    final actor = _service.currentUser?.id;
    if (actor == null) return;
    _queue.removeWhere(
      (item) => item.orderNumber == orderNumber && item.actorId == actor,
    );
    _enqueueWrite(() => _removePersisted(actor, orderNumber));
    notifyListeners();
  }

  void discardConflicts() {
    final conflicts = pending.where((item) => item.conflict != null).toList();
    for (final item in conflicts) {
      _queue.remove(item);
      _enqueueWrite(() => _removePersisted(item.actorId, item.orderNumber));
    }
    if (conflicts.isNotEmpty) notifyListeners();
  }

  /// Reproducción en memoria (demostración local). Conserva su contrato
  /// síncrono para las pruebas y las pantallas existentes.
  int syncNow() {
    if (isOffline || _service.usesFirebase) return 0;
    var synced = 0;
    for (final action in List<PendingDelivery>.from(pending)) {
      PharmacyOrder? order;
      for (final candidate in _service.orders) {
        if (candidate.number == action.orderNumber) {
          order = candidate;
          break;
        }
      }
      if (order == null) {
        action.conflict = 'Pedido no disponible para este usuario.';
        continue;
      }
      final applied = _service.performOrderAction(
        order,
        action.action,
        reason: action.reason ?? '',
        note: action.note,
        eventId: action.id,
        expectedAttemptId: action.attemptId,
        occurredAt: action.registeredAt,
      );
      if (applied) {
        _queue.remove(action);
        synced++;
      } else {
        action.conflict =
            _service.lastOrderError ??
            'Conflicto de estado. Revisa el pedido antes de reintentar.';
      }
    }
    notifyListeners();
    return synced;
  }

  /// Sincronización durable: reproduce contra Firestore y actualiza la cola.
  Future<int> sync() async {
    final runner = _runner;
    if (runner == null) return syncNow();
    if (isOffline) return 0;
    final actor = _service.uid ?? _service.currentUser?.id;
    if (actor == null) return 0;
    // Nunca se escribe con una sesión sin revalidar (por ejemplo, tras abrir
    // sin red con el perfil local). Si la validación falla, la cola se
    // conserva intacta para el siguiente intento.
    final validator = _sessionValidator;
    if (validator != null) {
      final valid = await validator();
      if (!valid || (_service.uid ?? _service.currentUser?.id) != actor) {
        lastError =
            'No se pudo validar la sesión. Tus entregas siguen guardadas.';
        notifyListeners();
        return 0;
      }
    }
    await flush();
    var synced = 0;
    for (final action in List<PendingDelivery>.from(pending)) {
      if ((_service.uid ?? _service.currentUser?.id) != actor) {
        lastError = 'La sesión cambió. La cola se conserva.';
        break;
      }
      final result = await runner(action);
      if ((_service.uid ?? _service.currentUser?.id) != actor) {
        lastError = 'La sesión cambió. La cola se conserva.';
        break;
      }
      switch (result.status) {
        case SyncActionStatus.applied:
          _queue.remove(action);
          _enqueueWrite(
            () => _removePersisted(action.actorId, action.orderNumber),
          );
          await flush();
          synced++;
        case SyncActionStatus.conflict:
          action.conflict = result.message ?? 'Conflicto de estado.';
          action.attempts++;
          _enqueueWrite(() => _updatePersisted(action));
          await flush();
        case SyncActionStatus.retry:
          action.lastError = result.message;
          action.attempts++;
          _enqueueWrite(() => _updatePersisted(action));
          await flush();
      }
    }
    notifyListeners();
    return synced;
  }

  /// Ejecutor remoto usado por [attachDurable].
  Future<SyncActionResult> runRemoteAction(PendingDelivery action) async {
    final uid = _service.uid ?? _service.currentUser?.id;
    if (uid == null || action.actorId != uid) {
      return const SyncActionResult.conflict(
        'La sesión cambió. Vuelve a entrar con la misma cuenta.',
      );
    }
    final deliveryId = action.deliveryId;
    if (deliveryId == null) {
      return const SyncActionResult.conflict('Entrega no identificada.');
    }
    final target = action.remoteState ?? _stateFor(action.action);
    try {
      final snapshot = await FirebaseEnvironment.firestore
          .doc('entregas/$deliveryId')
          .get(const GetOptions(source: Source.server));
      if ((_service.uid ?? _service.currentUser?.id) != uid) {
        return const SyncActionResult.conflict(
          'La sesión cambió. Vuelve a entrar con la misma cuenta.',
        );
      }
      if (!snapshot.exists) {
        return const SyncActionResult.conflict(
          'La entrega ya no está disponible para esta cuenta.',
        );
      }
      final data = snapshot.data() ?? const <String, dynamic>{};
      final current = (data['estado'] ?? '').toString();
      // Idempotencia: si el servidor ya aplicó el destino, no se repite.
      if (current == target) return const SyncActionResult.applied();
      if (['entregado', 'fallida', 'cancelada'].contains(current)) {
        return SyncActionResult.conflict(
          'La entrega ya fue cerrada como "$current".',
        );
      }
      final schema = (data['schema_version'] ?? action.schemaVersion ?? '')
          .toString();
      await FirestoreLogisticsDataSource().transition(
        DeliveryRecord(deliveryId, {'schema_version': schema}),
        target,
        reason: action.reason ?? '',
        note: action.note,
      );
      return const SyncActionResult.applied();
    } on StateError catch (error) {
      return SyncActionResult.conflict(
        error.message.toString().isEmpty
            ? 'La entrega cambió de estado.'
            : error.message.toString(),
      );
    } on FirebaseException catch (error) {
      if (error.code == 'unavailable' ||
          error.code == 'deadline-exceeded' ||
          error.code == 'network-request-failed') {
        return SyncActionResult.retry(
          'Sin conexión. Se reintentará al recuperar la señal.',
        );
      }
      return SyncActionResult.conflict(
        error.message ?? 'No se pudo registrar la entrega.',
      );
    } catch (error) {
      return SyncActionResult.retry(
        'No se pudo verificar el resultado: ${error.runtimeType}.',
      );
    }
  }

  Future<void> _persist(PendingDelivery action) async {
    final store = _store;
    if (store == null) return;
    try {
      await store.add(_toRecord(action));
    } catch (error) {
      debugPrint('No se pudo guardar la acción offline: ${error.runtimeType}');
    }
  }

  Future<void> _updatePersisted(PendingDelivery action) async {
    final store = _store;
    if (store == null) return;
    try {
      await store.update(_toRecord(action));
    } catch (error) {
      debugPrint(
        'No se pudo actualizar la acción offline: ${error.runtimeType}',
      );
    }
  }

  Future<void> _removePersisted(String uid, String orderNumber) async {
    final store = _store;
    if (store == null) return;
    try {
      await store.removeByOrder(uid, orderNumber);
    } catch (error) {
      debugPrint('No se pudo borrar la acción offline: ${error.runtimeType}');
    }
  }

  String _newId(DateTime now) =>
      '${_service.currentUser!.id}-${now.microsecondsSinceEpoch}-${++_sequence}';

  static OrderAction _actionFor(String state) => switch (state) {
    'en_ruta' => OrderAction.dispatch,
    'fallida' => OrderAction.fail,
    _ => OrderAction.deliver,
  };

  static String _stateFor(OrderAction action) => switch (action) {
    OrderAction.dispatch => 'en_ruta',
    OrderAction.fail || OrderAction.incident => 'fallida',
    _ => 'entregado',
  };

  static PendingActionRecord _toRecord(PendingDelivery action) =>
      PendingActionRecord(
        id: action.id,
        uid: action.actorId,
        orderNumber: action.orderNumber,
        action: action.action.name,
        createdAt: action.registeredAt,
        deliveryId: action.deliveryId,
        remoteState: action.remoteState,
        schemaVersion: action.schemaVersion,
        attemptId: action.attemptId,
        reason: action.reason ?? '',
        note: action.note,
        attempts: action.attempts,
        lastError: action.lastError,
        conflict: action.conflict,
      );

  static PendingDelivery _fromRecord(PendingActionRecord record) =>
      PendingDelivery(
          id: record.id,
          orderNumber: record.orderNumber,
          action: OrderAction.values.firstWhere(
            (value) => value.name == record.action,
            orElse: () => OrderAction.deliver,
          ),
          registeredAt: record.createdAt,
          actorId: record.uid,
          attemptId: record.attemptId,
          reason: record.reason,
          note: record.note,
          deliveryId: record.deliveryId,
          remoteState: record.remoteState,
          schemaVersion: record.schemaVersion,
        )
        ..attempts = record.attempts
        ..lastError = record.lastError
        ..conflict = record.conflict;

  @override
  void dispose() {
    _service.removeListener(_onSessionChanged);
    super.dispose();
  }
}
