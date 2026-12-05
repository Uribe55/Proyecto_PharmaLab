import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/datasources/cart_store.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

/// Carrito de pedido compartido por las pantallas del cliente.
///
/// El estado vive en memoria para que la UI siga siendo síncrona. Cuando la
/// aplicación adjunta un [CartStore] (arranque real), cada cambio se persiste
/// por UID y se restaura al volver a iniciar sesión con esa misma cuenta.
class CartService extends ChangeNotifier {
  CartService._({this._store});

  /// Constructor para pruebas con un almacén en memoria.
  @visibleForTesting
  CartService.forTesting({CartStore? store}) : this._(store: store);

  static final CartService instance = CartService._();

  CartStore? _store;
  final List<CartItem> _items = [];
  String? _ownerId;
  int _generation = 0;
  Future<void> _writeChain = Future<void>.value();

  /// Adjunta el almacén local. Se llama desde los puntos de entrada reales,
  /// nunca desde pruebas que no quieren tocar disco.
  void attachStore(CartStore store) {
    _store = store;
    final owner = _ownerId;
    if (owner != null) unawaited(_restore(owner, _generation));
  }

  /// Espera a que terminen las escrituras pendientes (útil en pruebas).
  Future<void> flush() => _writeChain;

  Future<void> bindSession(String? ownerId) async {
    if (_ownerId == ownerId) return;
    _ownerId = ownerId;
    _generation++;
    _items.clear();
    notifyListeners();
    if (ownerId != null) await _restore(ownerId, _generation);
  }

  Future<void> _restore(String uid, int generation) async {
    final store = _store;
    if (store == null) return;
    try {
      final rows = await store.read(uid);
      if (_ownerId != uid || _generation != generation || _items.isNotEmpty) {
        return;
      }
      final restored = <CartItem>[];
      for (final row in rows) {
        final item = _itemFromJson(row);
        if (item != null) restored.add(item);
      }
      if (restored.isEmpty) return;
      _items
        ..clear()
        ..addAll(restored);
      notifyListeners();
    } catch (error) {
      debugPrint('No se pudo restaurar el carrito: ${error.runtimeType}');
    }
  }

  /// Actualiza datos sin cambiar silenciosamente las cantidades seleccionadas.
  void reconcile(List<Product> products) {
    final byId = {for (final product in products) product.cartKey: product};
    for (final item in _items) {
      final latest = byId[item.product.cartKey];
      item.availableInCatalog = latest != null;
      if (latest != null) {
        item.priceChanged =
            item.priceChanged || latest.price != item.product.price;
        item.product = latest;
      }
    }
    if (_items.isNotEmpty) {
      _persist();
      notifyListeners();
    }
  }

  List<CartItem> get items => List.unmodifiable(_items);

  bool get isEmpty => _items.isEmpty;

  bool get isNotEmpty => _items.isNotEmpty;

  int get lineCount => _items.length;

  int get totalUnits => _items.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal => _items.fold(0.0, (sum, item) => sum + item.subtotal);

  int quantityFor(Product product) {
    for (final item in _items) {
      if (item.product.cartKey == product.cartKey) return item.quantity;
    }
    return 0;
  }

  /// Unidades que todavía pueden agregarse sin superar el stock (RF-09).
  int remainingFor(Product product) {
    final remaining = maximumFor(product) - quantityFor(product);
    return remaining < 0 ? 0 : remaining;
  }

  int maximumFor(Product product) {
    if (product.inventoryStock == null) return product.stock;
    final other = _items
        .where(
          (item) =>
              item.product.id == product.id &&
              item.product.cartKey != product.cartKey,
        )
        .fold(
          0,
          (sum, item) => sum + item.quantity * item.product.inventoryFactor,
        );
    final available = product.inventoryStock! - other;
    return available <= 0 ? 0 : available ~/ product.inventoryFactor;
  }

  bool get hasInventoryConflict =>
      _items.any((item) => item.quantity > maximumFor(item.product));

  /// Devuelve `false` si la cantidad solicitada supera el stock.
  bool add(Product product, {int quantity = 1}) {
    if (quantity <= 0 || product.stock <= 0) return false;

    final index = _items.indexWhere(
      (item) => item.product.cartKey == product.cartKey,
    );
    final current = index == -1 ? 0 : _items[index].quantity;

    if (current + quantity > maximumFor(product)) return false;

    if (index == -1) {
      _items.add(CartItem(product: product, quantity: quantity));
    } else {
      _items[index].product = product;
      _items[index].quantity += quantity;
    }

    _persist();
    notifyListeners();
    return true;
  }

  bool increment(Product product) => add(product);

  void decrement(Product product) {
    final index = _items.indexWhere(
      (item) => item.product.cartKey == product.cartKey,
    );
    if (index == -1) return;

    if (_items[index].quantity > 1) {
      _items[index].quantity -= 1;
    } else {
      _items.removeAt(index);
    }
    _persist();
    notifyListeners();
  }

  /// Ajusta la cantidad de una línea respetando el stock disponible.
  void setQuantity(Product product, int quantity) {
    final index = _items.indexWhere(
      (item) => item.product.cartKey == product.cartKey,
    );
    if (index == -1) return;

    if (quantity <= 0 || product.stock <= 0) {
      _items.removeAt(index);
      _persist();
      notifyListeners();
      return;
    }

    final maximum = maximumFor(product);
    if (maximum < 1) return;
    final capped = quantity > maximum ? maximum : quantity;
    if (_items[index].quantity == capped) return;

    _items[index].quantity = capped;
    _persist();
    notifyListeners();
  }

  void remove(Product product) {
    final before = _items.length;
    _items.removeWhere((item) => item.product.cartKey == product.cartKey);
    if (_items.length != before) {
      _persist();
      notifyListeners();
    }
  }

  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    _persist();
    notifyListeners();
  }

  void _persist() {
    final store = _store;
    final uid = _ownerId;
    if (store == null || uid == null) return;
    final payload = [
      for (final item in _items)
        {'quantity': item.quantity, 'product': _productToJson(item.product)},
    ];
    _writeChain = _writeChain.then((_) async {
      try {
        await store.write(uid, payload);
      } catch (error) {
        debugPrint('No se pudo guardar el carrito: ${error.runtimeType}');
      }
    });
  }

  static Map<String, dynamic> _productToJson(Product product) => {
    'id': product.id,
    'name': product.name,
    'brand': product.brand,
    'presentation': product.presentation,
    'category': product.category.name,
    'price': product.price,
    'stock': product.stock,
    'description': product.description,
    'isFeatured': product.isFeatured,
    'categoryId': product.categoryId,
    'categoryName': product.categoryName,
    'code': product.code,
    'concentration': product.concentration,
    'material': product.material,
    'size': product.size,
    'requiresExpiry': product.requiresExpiry,
    'unitOfMeasure': product.unitOfMeasure,
    'unitsPerPackage': product.unitsPerPackage,
    'presentationId': product.presentationId,
    'inventoryFactor': product.inventoryFactor,
    'inventoryStock': product.inventoryStock,
  };

  static CartItem? _itemFromJson(Map<String, dynamic> row) {
    final rawProduct = row['product'];
    final quantity = row['quantity'];
    if (rawProduct is! Map || quantity is! num) return null;
    final data = Map<String, dynamic>.from(rawProduct);
    final id = data['id'];
    final name = data['name'];
    if (id is! String || name is! String) return null;
    final categoryName = data['category'];
    final category = ProductCategory.values.firstWhere(
      (value) => value.name == categoryName,
      orElse: () => ProductCategory.insumosClinicos,
    );
    final product = Product(
      id: id,
      name: name,
      brand: data['brand'] as String? ?? '',
      presentation: data['presentation'] as String? ?? '',
      category: category,
      price: (data['price'] as num?)?.toDouble() ?? 0,
      stock: (data['stock'] as num?)?.toInt() ?? 0,
      description: data['description'] as String? ?? '',
      isFeatured: data['isFeatured'] as bool? ?? false,
      categoryId: data['categoryId'] as String? ?? '',
      categoryName: data['categoryName'] as String? ?? '',
      code: data['code'] as String? ?? '',
      concentration: data['concentration'] as String? ?? '',
      material: data['material'] as String? ?? '',
      size: data['size'] as String? ?? '',
      requiresExpiry: data['requiresExpiry'] as bool? ?? false,
      unitOfMeasure: data['unitOfMeasure'] as String? ?? '',
      unitsPerPackage: (data['unitsPerPackage'] as num?)?.toInt() ?? 0,
      presentationId: data['presentationId'] as String?,
      inventoryFactor: (data['inventoryFactor'] as num?)?.toInt() ?? 1,
      inventoryStock: (data['inventoryStock'] as num?)?.toInt(),
    );
    return CartItem(product: product, quantity: quantity.toInt());
  }
}
