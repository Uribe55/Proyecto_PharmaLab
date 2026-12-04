part of '../pharma_service.dart';

/// Consultas del catálogo local de demostración.
mixin _PharmaCatalog on _PharmaServiceState {
  Future<Map<String, String>> inventoryCategories() async {
    if (!usesFirebase) return {};
    final snapshot = await _db.collection('categorias').get();
    return {
      for (final doc in snapshot.docs)
        if (doc.data()['estado'] != false)
          doc.id: (doc.data()['nombre'] ?? doc.id).toString(),
    };
  }

  List<Product> get products => List.unmodifiable(_products);

  List<Product> get featuredProducts =>
      _products.where((product) => product.isFeatured).toList();

  int get productsInStock =>
      _products.where((product) => product.isAvailable).length;

  Product? productById(String id) {
    for (final product in _products) {
      if (product.id == id) return product;
    }
    return null;
  }

  /// RF-19: alta de producto desde el inventario administrativo.
  Future<String?> createProduct({
    required String name,
    required String brand,
    required String presentation,
    required ProductCategory category,
    required double price,
    required int stock,
    String description = '',
    String unitOfMeasure = 'Unidad',
    bool requiresExpiry = false,
    String categoryId = '',
    String code = '',
    String concentration = '',
    String material = '',
    String size = '',
    int unitsPerPackage = 1,
    String lotCode = '',
    DateTime? expiresAt,
  }) async {
    if (!_isAdmin) return 'Solo un administrador puede dar de alta productos.';
    if (name.trim().isEmpty) return 'Ingresa el nombre del producto.';
    if (presentation.trim().isEmpty) return 'Ingresa la presentación.';
    if (!price.isFinite || price <= 0) {
      return 'El precio debe ser mayor que cero.';
    }
    if (stock < 0) return 'El stock inicial no puede ser negativo.';
    if (unitsPerPackage <= 0) {
      return 'Las unidades por envase deben ser mayores que cero.';
    }
    if (unitOfMeasure.trim().isEmpty) return 'Ingresa la unidad de venta.';
    if (stock > 0 && requiresExpiry && expiresAt == null) {
      return 'Ingresa el vencimiento del lote inicial.';
    }
    if (expiresAt != null && !expiresAt.isAfter(DateTime.now())) {
      return 'El vencimiento debe ser una fecha futura.';
    }

    if (!usesFirebase) {
      final product = Product(
        id: 'p-${DateTime.now().microsecondsSinceEpoch}',
        name: name.trim(),
        brand: brand.trim(),
        presentation: presentation.trim(),
        category: category,
        price: price,
        stock: stock,
        description: description.trim(),
        unitOfMeasure: unitOfMeasure.trim(),
        requiresExpiry: requiresExpiry,
        code: code.trim(),
        concentration: concentration.trim(),
        material: material.trim(),
        size: size.trim(),
        unitsPerPackage: unitsPerPackage,
      );
      _products.insert(0, product);
      notifyListeners();
      return null;
    }

    try {
      final resolvedCategoryId = categoryId.isEmpty
          ? await _resolveCategoryId(category)
          : categoryId;
      final categoryDoc = await _db
          .collection('categorias')
          .doc(resolvedCategoryId)
          .get();
      if (!categoryDoc.exists) return 'La categoría seleccionada ya no existe.';
      await _runInventoryTransaction((batch) async {
        final reference = await _nextInventoryId(batch, 'productos', 'PROD');
        final lot = stock > 0
            ? await _nextInventoryId(batch, 'lotes', 'LOTE')
            : null;
        final categoryState = await batch.get(categoryDoc.reference);
        if (categoryState.data()?['estado'] == false) {
          throw StateError('La categoría está inactiva.');
        }
        _advanceInventoryCounter(batch, 'productos', reference.id, 'PROD');
        if (lot != null) {
          _advanceInventoryCounter(batch, 'lotes', lot.id, 'LOTE');
        }
        batch.update(categoryDoc.reference, {
          'revision_inventario': FieldValue.increment(1),
        });
        batch.set(reference, {
          'nombre': name.trim(),
          'codigo': code.trim(),
          'concentracion': concentration.trim(),
          'material': material.trim(),
          'talla': size.trim(),
          'marca': brand.trim(),
          'descripcion': description.trim(),
          'presentacion': presentation.trim(),
          'categoria_id': resolvedCategoryId,
          'categoria': (categoryState.data()?['nombre'] ?? category.label)
              .toString(),
          'precio': price,
          'stock': stock,
          'lote_inicial_id': lot?.id,
          'requiere_vencimiento': requiresExpiry,
          'destacado': false,
          'unidad_medida': unitOfMeasure.trim(),
          'unidad_por_envase': unitsPerPackage,
          'estado': true,
        });
        if (stock > 0) {
          final movement = _db.collection('movimientos_inventario').doc();
          batch.set(lot!, {
            'producto_id': reference.id,
            'producto_nombre': name.trim(),
            'codigo_lote': lotCode.trim().isEmpty ? 'INICIAL' : lotCode.trim(),
            'cantidad_disponible': stock,
            'fecha_ingreso': FieldValue.serverTimestamp(),
            'ultimo_movimiento_id': movement.id,
            'fecha_vencimiento': expiresAt == null
                ? null
                : Timestamp.fromDate(expiresAt),
            'estado': true,
          });
          batch.set(
            movement,
            _inventoryMovement(lot.id, reference.id, stock, 0, 'Alta inicial'),
          );
        }
      });
      notifyListeners();
      return null;
    } on FirebaseException catch (e) {
      return _firestoreWriteError(e, 'el alta del producto');
    } on StateError catch (e) {
      return e.message;
    } catch (_) {
      return 'No se pudo dar de alta el producto.';
    }
  }

  /// RF-19: actualización del precio de venta.
  Future<String?> updateProductPrice(String productId, double price) async {
    if (!_isAdmin) return 'Solo un administrador puede cambiar precios.';
    if (!price.isFinite || price <= 0) {
      return 'El precio debe ser mayor que cero.';
    }

    final index = _products.indexWhere((product) => product.id == productId);
    if (!usesFirebase && index >= 0) {
      _products[index] = _products[index].copyWith(price: price);
      notifyListeners();
    }

    if (!usesFirebase) {
      return index >= 0 ? null : 'No encontramos el producto.';
    }
    try {
      await _db.collection('productos').doc(productId).update({
        'precio': price,
      });
      notifyListeners();
      return null;
    } on FirebaseException catch (e) {
      return _firestoreWriteError(e, 'la actualización del precio');
    } on StateError catch (e) {
      return e.message;
    } catch (_) {
      return 'No se pudo actualizar el precio.';
    }
  }

  /// RF-19: registro de ingreso de mercadería (aumento de stock).
  Future<String?> registerStockEntry(
    String productId,
    int quantity, {
    String lotCode = '',
    DateTime? expiresAt,
  }) async {
    if (!_isAdmin) return 'Solo un administrador puede registrar ingresos.';
    if (quantity <= 0) return 'La cantidad debe ser mayor que cero.';

    final index = _products.indexWhere((product) => product.id == productId);
    final product = index >= 0 ? _products[index] : null;
    if (!usesFirebase && product == null) {
      return 'No encontramos el producto.';
    }
    if (!usesFirebase && product != null) {
      _products[index] = product.copyWith(stock: product.stock + quantity);
      notifyListeners();
    }

    if (!usesFirebase) return null;

    try {
      await _runInventoryTransaction((tx) async {
        final productRef = _db.collection('productos').doc(productId);
        final current = await tx.get(productRef);
        if (!current.exists || current.data()?['estado'] == false) {
          throw StateError('El producto no existe o está inactivo.');
        }
        if (current.data()?['requiere_vencimiento'] == true &&
            expiresAt == null) {
          throw StateError('Ingresa el vencimiento.');
        }
        if (expiresAt != null && !expiresAt.isAfter(DateTime.now())) {
          throw StateError('El vencimiento debe ser futuro.');
        }
        final lot = await _nextInventoryId(tx, 'lotes', 'LOTE');
        _advanceInventoryCounter(tx, 'lotes', lot.id, 'LOTE');
        final movement = _db.collection('movimientos_inventario').doc();
        tx.set(lot, {
          'producto_id': productId,
          'producto_nombre': current.data()?['nombre'] ?? '',
          'codigo_lote': lotCode.trim().isEmpty
              ? 'ING-${DateTime.now().millisecondsSinceEpoch}'
              : lotCode.trim(),
          'cantidad_disponible': quantity,
          'fecha_ingreso': FieldValue.serverTimestamp(),
          'ultimo_movimiento_id': movement.id,
          'fecha_vencimiento': expiresAt == null
              ? null
              : Timestamp.fromDate(expiresAt),
          'estado': true,
        });
        tx.set(
          movement,
          _inventoryMovement(
            lot.id,
            productId,
            quantity,
            0,
            'Entrada de mercadería',
          ),
        );
      });
      notifyListeners();
      return null;
    } on FirebaseException catch (e) {
      return _firestoreWriteError(e, 'el ingreso de mercadería');
    } on StateError catch (e) {
      return e.message;
    } catch (_) {
      return 'No se pudo registrar el ingreso de mercadería.';
    }
  }

  bool get _isAdmin => _currentUser?.role == UserRole.administrador;

  // Una carrera de getAfter puede devolver permission-denied antes de que
  // Firestore reintente. Releer todo permite avanzar sin reutilizar IDs.
  Future<void> _runInventoryTransaction(
    Future<void> Function(Transaction) action,
  ) async {
    for (var attempt = 0; ; attempt++) {
      try {
        await _db.runTransaction(action);
        return;
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied' || attempt >= 2) rethrow;
      }
    }
  }

  Future<String> _resolveCategoryId(ProductCategory category) async {
    final match = await _db
        .collection('categorias')
        .where('nombre', isEqualTo: category.label)
        .limit(1)
        .get();
    if (match.docs.isNotEmpty) return match.docs.first.id;
    throw StateError('Selecciona una categoría existente.');
  }

  Future<DocumentReference<Map<String, dynamic>>> _nextInventoryId(
    Transaction tx,
    String kind,
    String prefix,
  ) async {
    final counter = await tx.get(_db.doc('configuracion/contadores_$kind'));
    final data = counter.data();
    final number = data?['ultimo_numero'];
    if (number is! int ||
        number < 0 ||
        number >= 999999999 ||
        data?['ultimo_id'] != inventoryId(prefix, number)) {
      throw StateError(
        'Configura correctamente configuracion/contadores_$kind.',
      );
    }
    final id = inventoryId(prefix, number + 1);
    final ref = _db
        .collection(kind == 'lotes' ? 'lotes_productos' : kind)
        .doc(id);
    if ((await tx.get(ref)).exists) {
      throw StateError('El identificador $id ya existe. Revisa el contador.');
    }
    return ref;
  }

  void _advanceInventoryCounter(
    Transaction tx,
    String kind,
    String id,
    String prefix,
  ) {
    tx.update(_db.doc('configuracion/contadores_$kind'), {
      'ultimo_id': id,
      'ultimo_numero': int.parse(id.substring(prefix.length)),
    });
  }

  Map<String, dynamic> _inventoryMovement(
    String lot,
    String product,
    int delta,
    int before,
    String reason,
  ) => {
    'lote_id': lot,
    'producto_id': product,
    'cantidad': delta,
    'antes': before,
    'despues': before + delta,
    'motivo': reason.trim(),
    'usuario_id': _currentUser!.id,
    'fecha': FieldValue.serverTimestamp(),
  };

  Stream<QuerySnapshot<Map<String, dynamic>>> watchInventoryCollection(
    String collection,
  ) => _db.collection(collection).snapshots();

  Future<String?> saveInventoryProduct(
    String id,
    Map<String, dynamic> fields,
  ) async {
    if (!_isAdmin) {
      return 'Solo un administrador puede editar productos.';
    }
    final price = fields['precio'];
    if (price is! num ||
        !price.isFinite ||
        price <= 0 ||
        (fields['nombre'] ?? '').toString().trim().isEmpty ||
        (fields['presentacion'] ?? '').toString().trim().isEmpty ||
        FirestoreProductFields.unit(fields).isEmpty ||
        fields['unidad_por_envase'] is! int ||
        (fields['unidad_por_envase'] as int) <= 0) {
      return 'Revisa nombre, presentación, unidad, precio y unidades por envase.';
    }
    try {
      await _db.runTransaction((tx) async {
        final ref = _db.collection('productos').doc(id);
        final old = await tx.get(ref);
        if (!old.exists) throw StateError('El producto ya no existe.');
        final category = _db
            .collection('categorias')
            .doc(fields['categoria_id'] as String);
        final cat = await tx.get(category);
        if (!cat.exists ||
            (fields['estado'] == true && cat.data()?['estado'] == false)) {
          throw StateError('Selecciona una categoría activa.');
        }
        tx.update(ref, {
          ...FirestoreProductFields.update(fields),
          'categoria': cat.data()!['nombre'],
        });
        tx.update(category, {'revision_inventario': FieldValue.increment(1)});
      });
      notifyListeners();
      return null;
    } catch (e) {
      return 'No se pudo guardar: $e';
    }
  }

  Future<String?> saveInventoryCategory(
    String? id,
    String name,
    String description,
    bool active,
  ) async {
    if (!_isAdmin) return 'Solo un administrador puede gestionar categorías.';
    if (name.trim().isEmpty) return 'Ingresa un nombre.';
    try {
      // La lectura previa se protege con contador y revisiones dentro de la transacción.
      final counterRef = _db.doc('configuracion/contadores_categorias');
      final before = await counterRef.get();
      final categories = await _db.collection('categorias').get();
      final original = id == null
          ? null
          : await _db.collection('categorias').doc(id).get();
      if (!active && id != null) {
        final products = await _db
            .collection('productos')
            .where('categoria_id', isEqualTo: id)
            .where('estado', isEqualTo: true)
            .limit(1)
            .get();
        if (products.docs.isNotEmpty) {
          return 'Desactiva o reasigna primero los productos activos de esta categoría.';
        }
      }
      await _db.runTransaction((tx) async {
        final counter = await tx.get(counterRef);
        if (counter.data()?['ultimo_numero'] !=
                before.data()?['ultimo_numero'] ||
            counter.data()?['revision'] != before.data()?['revision']) {
          throw StateError('El catálogo cambió. Intenta de nuevo.');
        }
        for (final doc in categories.docs) {
          final current = await tx.get(doc.reference);
          if (doc.id != id &&
              normalizeInventoryName(
                    (current.data()?['nombre'] ?? '').toString(),
                  ) ==
                  normalizeInventoryName(name)) {
            throw StateError('Ya existe una categoría con este nombre.');
          }
        }
        final ref = id == null
            ? await _nextInventoryId(tx, 'categorias', 'CAT')
            : _db.collection('categorias').doc(id);
        if (original != null) {
          final current = await tx.get(ref);
          if (current.data()?['revision_inventario'] !=
              original.data()?['revision_inventario']) {
            throw StateError('La categoría cambió. Intenta de nuevo.');
          }
        }
        if (id == null) {
          _advanceInventoryCounter(tx, 'categorias', ref.id, 'CAT');
        }
        tx.update(counterRef, {'revision': FieldValue.increment(1)});
        tx.set(ref, {
          'nombre': name.trim(),
          'descripcion': description.trim(),
          'estado': active,
          'revision_inventario': FieldValue.increment(1),
        }, SetOptions(merge: true));
      });
      notifyListeners();
      return null;
    } catch (e) {
      return 'No se pudo guardar la categoría: $e';
    }
  }

  Future<String?> adjustInventory(String id, int delta, String reason) async {
    if (!_isAdmin) return 'Solo un administrador puede ajustar inventario.';
    if (delta == 0 || reason.trim().isEmpty) {
      return 'Indica una cantidad distinta de cero y un motivo.';
    }
    try {
      await _db.runTransaction((tx) async {
        final ref = _db.collection('lotes_productos').doc(id);
        final lot = await tx.get(ref);
        final before = lot.data()?['cantidad_disponible'];
        if (before is! int || before + delta < 0) {
          throw StateError(
            'El ajuste deja stock negativo o el lote no existe.',
          );
        }
        final movement = _db.collection('movimientos_inventario').doc();
        tx.update(ref, {
          'cantidad_disponible': before + delta,
          'ultimo_movimiento_id': movement.id,
        });
        tx.set(movement, {
          'lote_id': id,
          'producto_id': lot.data()!['producto_id'],
          'cantidad': delta,
          'antes': before,
          'despues': before + delta,
          'motivo': reason.trim(),
          'usuario_id': _currentUser!.id,
          'fecha': FieldValue.serverTimestamp(),
        });
      });
      notifyListeners();
      return null;
    } catch (e) {
      return 'No se pudo ajustar: $e';
    }
  }

  String _firestoreWriteError(FirebaseException e, String action) {
    if (e.code == 'permission-denied') {
      return 'Firestore denegó $action. Revisa las reglas de seguridad.';
    }
    if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
      return 'No se pudo completar $action. Revisa tu conexión.';
    }
    return 'No se pudo completar $action (${e.code}).';
  }
}
