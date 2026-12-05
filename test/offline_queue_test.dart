import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/data/datasources/offline_action_store.dart';
import 'package:proyecto_final_movil/data/repositories/logistics_repository.dart';
import 'package:proyecto_final_movil/models/app_user.dart';
import 'package:proyecto_final_movil/services/pharma_service.dart';
import 'package:proyecto_final_movil/services/sync_service.dart';

/// Sesión mínima para probar la cola sin inicializar Firebase.
class _FakeSession extends ChangeNotifier implements PharmaService {
  _FakeSession(this.user);

  final AppUser? user;

  @override
  AppUser? get currentUser => user;

  @override
  String? get uid => user?.id;

  @override
  bool get usesFirebase => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MemoryOfflineStore implements OfflineActionStore {
  final Map<String, PendingActionRecord> rows = {};

  @override
  Future<List<PendingActionRecord>> read(String uid) async => [
    for (final row in rows.values)
      if (row.uid == uid) row,
  ];

  @override
  Future<void> add(PendingActionRecord record) async {
    rows[record.id] = record;
  }

  @override
  Future<void> update(PendingActionRecord record) async {
    rows[record.id] = record;
  }

  @override
  Future<void> remove(String id) async {
    rows.remove(id);
  }

  @override
  Future<void> removeByOrder(String uid, String orderNumber) async {
    rows.removeWhere(
      (_, row) => row.uid == uid && row.orderNumber == orderNumber,
    );
  }
}

AppUser _driver(String id) => AppUser(
  id: id,
  name: 'Repartidor $id',
  email: '$id@rep.pharma.com',
  phone: '',
  role: UserRole.repartidor,
);

DeliveryRecord _delivery(String id) =>
    DeliveryRecord(id, {'pedido_numero': 'PED-$id', 'estado': 'en_ruta'});

void main() {
  test('La cola durable sobrevive al reinicio y conserva el actor', () async {
    final store = _MemoryOfflineStore();
    final session = _FakeSession(_driver('uid-a'));
    final sync = SyncService(service: session);
    sync.attachDurable(
      store: store,
      runner: (_) async => const SyncActionResult.applied(),
    );
    await sync.loadDurable();

    expect(sync.queueRemote(_delivery('d1'), 'entregado'), isTrue);
    await sync.flush();
    expect(store.rows, hasLength(1));

    final restarted = SyncService(service: session);
    restarted.attachDurable(
      store: store,
      runner: (_) async => const SyncActionResult.applied(),
    );
    await restarted.loadDurable();
    expect(restarted.pendingCount, 1);
    expect(restarted.pending.single.deliveryId, 'd1');
    expect(restarted.pending.single.actorId, 'uid-a');

    sync.dispose();
    restarted.dispose();
  });

  test('Sincronizar aplica la acción y borra la fila persistida', () async {
    final store = _MemoryOfflineStore();
    final session = _FakeSession(_driver('uid-a'));
    final sync = SyncService(service: session);
    sync.attachDurable(
      store: store,
      runner: (_) async => const SyncActionResult.applied(),
    );
    await sync.loadDurable();
    sync.queueRemote(_delivery('d1'), 'entregado');
    await sync.flush();

    final applied = await sync.sync();
    await sync.flush();
    expect(applied, 1);
    expect(sync.pendingCount, 0);
    expect(store.rows, isEmpty);
    sync.dispose();
  });

  test('Un conflicto permanece visible y acumula intentos', () async {
    final store = _MemoryOfflineStore();
    final session = _FakeSession(_driver('uid-a'));
    final sync = SyncService(service: session);
    sync.attachDurable(
      store: store,
      runner: (_) async => const SyncActionResult.conflict('Ya fue cerrada.'),
    );
    await sync.loadDurable();
    sync.queueRemote(_delivery('d1'), 'entregado');
    await sync.flush();

    await sync.sync();
    expect(sync.pendingCount, 1);
    expect(sync.pending.single.conflict, 'Ya fue cerrada.');
    expect(sync.pending.single.attempts, 1);
    expect(sync.hasConflicts, isTrue);

    sync.discardConflicts();
    await sync.flush();
    expect(sync.pendingCount, 0);
    expect(store.rows, isEmpty);
    sync.dispose();
  });

  test(
    'Sincronizar espera la escritura pendiente y no deja filas huérfanas',
    () async {
      final store = _MemoryOfflineStore();
      final session = _FakeSession(_driver('uid-a'));
      final sync = SyncService(service: session);
      sync.attachDurable(
        store: store,
        runner: (_) async => const SyncActionResult.applied(),
      );
      await sync.loadDurable();

      sync.queueRemote(_delivery('d1'), 'entregado');
      await sync.sync();
      await sync.flush();
      expect(sync.pendingCount, 0);
      expect(store.rows, isEmpty);
      sync.dispose();
    },
  );

  test('La red caída frena el envío y la reconexión vacía la cola', () async {
    final store = _MemoryOfflineStore();
    final session = _FakeSession(_driver('uid-a'));
    final sync = SyncService(service: session);
    sync.attachDurable(
      store: store,
      runner: (_) async => const SyncActionResult.applied(),
    );
    await sync.loadDurable();

    sync.setNetworkAvailable(false);
    expect(sync.isOffline, isTrue);
    sync.queueRemote(_delivery('d1'), 'entregado');
    await sync.flush();
    expect(await sync.sync(), 0);
    expect(sync.pendingCount, 1);

    sync.setNetworkAvailable(true);
    await sync.sync();
    await sync.flush();
    expect(sync.isOffline, isFalse);
    expect(sync.pendingCount, 0);
    expect(store.rows, isEmpty);
    sync.dispose();
  });

  test('La cola de un UID no se carga para otra cuenta', () async {
    final store = _MemoryOfflineStore();
    final sessionA = _FakeSession(_driver('uid-a'));
    final syncA = SyncService(service: sessionA);
    syncA.attachDurable(
      store: store,
      runner: (_) async => const SyncActionResult.applied(),
    );
    await syncA.loadDurable();
    syncA.queueRemote(_delivery('d1'), 'entregado');
    await syncA.flush();

    final sessionB = _FakeSession(_driver('uid-b'));
    final syncB = SyncService(service: sessionB);
    syncB.attachDurable(
      store: store,
      runner: (_) async => const SyncActionResult.applied(),
    );
    await syncB.loadDurable();
    expect(syncB.pendingCount, 0);

    syncA.dispose();
    syncB.dispose();
  });

  test('Sin revalidación de sesión no se envía y la cola se conserva', () async {
    final store = _MemoryOfflineStore();
    final session = _FakeSession(_driver('uid-a'));
    final sync = SyncService(service: session);
    var runs = 0;
    sync.attachDurable(
      store: store,
      runner: (_) async {
        runs++;
        return const SyncActionResult.applied();
      },
      sessionValidator: () async => false,
    );
    await sync.loadDurable();
    sync.queueRemote(_delivery('d1'), 'entregado');
    await sync.flush();

    expect(await sync.sync(), 0);
    expect(runs, 0);
    expect(sync.pendingCount, 1);
    expect(sync.lastError, contains('validar'));
    sync.dispose();
  });

  test('La revalidación exitosa permite reproducir la cola', () async {    final store = _MemoryOfflineStore();
    final session = _FakeSession(_driver('uid-a'));
    final sync = SyncService(service: session);
    var validated = false;
    sync.attachDurable(
      store: store,
      runner: (_) async => const SyncActionResult.applied(),
      sessionValidator: () async {
        validated = true;
        return true;
      },
    );
    await sync.loadDurable();
    sync.queueRemote(_delivery('d1'), 'entregado');
    await sync.flush();

    expect(await sync.sync(), 1);
    expect(validated, isTrue);
    expect(sync.pendingCount, 0);
    sync.dispose();
  });

  test('El conflicto se conserva tras reiniciar la aplicación', () async {
    final store = _MemoryOfflineStore();
    final session = _FakeSession(_driver('uid-a'));
    final sync = SyncService(service: session);
    sync.attachDurable(
      store: store,
      runner: (_) async =>
          const SyncActionResult.conflict('La entrega ya fue cerrada.'),
    );
    await sync.loadDurable();
    sync.queueRemote(_delivery('d1'), 'entregado');
    await sync.flush();
    await sync.sync();
    expect(sync.pending.single.conflict, 'La entrega ya fue cerrada.');
    sync.dispose();

    final restarted = SyncService(service: session);
    restarted.attachDurable(
      store: store,
      runner: (_) async => const SyncActionResult.applied(),
    );
    await restarted.loadDurable();
    expect(restarted.pending.single.conflict, 'La entrega ya fue cerrada.');
    expect(restarted.hasConflicts, isTrue);
    restarted.dispose();
  });
}
