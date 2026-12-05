import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/data/datasources/cart_store.dart';
import 'package:proyecto_final_movil/services/cart_service.dart';
import 'package:proyecto_final_movil/services/seed_data.dart';

/// Almacén en memoria con la misma forma que el almacén SQLite real.
class _MemoryCartStore implements CartStore {
  final Map<String, List<Map<String, dynamic>>> rows = {};

  @override
  Future<List<Map<String, dynamic>>> read(String uid) async =>
      List<Map<String, dynamic>>.from(rows[uid] ?? const []);

  @override
  Future<void> write(String uid, List<Map<String, dynamic>> items) async {
    rows[uid] = [for (final item in items) Map<String, dynamic>.from(item)];
  }
}

void main() {
  test('El carrito se restaura para el mismo UID tras reiniciar', () async {
    final store = _MemoryCartStore();
    final product = buildSeedProducts().first;
    final first = CartService.forTesting(store: store);

    await first.bindSession('uid-a');
    expect(first.add(product, quantity: 2), isTrue);
    await first.flush();
    expect(store.rows['uid-a'], isNotEmpty);

    final restarted = CartService.forTesting(store: store);
    await restarted.bindSession('uid-a');
    expect(restarted.quantityFor(product), 2);
    expect(restarted.totalUnits, 2);
  });

  test('Cada UID conserva su propio carrito y no ve líneas ajenas', () async {
    final store = _MemoryCartStore();
    final product = buildSeedProducts().first;
    final cart = CartService.forTesting(store: store);

    await cart.bindSession('uid-a');
    cart.add(product);
    await cart.flush();

    await cart.bindSession('uid-b');
    expect(cart.isEmpty, isTrue);
    expect(store.rows['uid-a'], isNotEmpty);

    await cart.bindSession('uid-a');
    expect(cart.quantityFor(product), 1);
  });

  test('Vaciar el carrito borra la fila persistida del UID', () async {
    final store = _MemoryCartStore();
    final product = buildSeedProducts().first;
    final cart = CartService.forTesting(store: store);

    await cart.bindSession('uid-a');
    cart.add(product);
    await cart.flush();
    expect(store.rows['uid-a'], isNotEmpty);

    cart.clear();
    await cart.flush();
    expect(store.rows['uid-a'], isEmpty);
  });
}
