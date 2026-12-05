import 'package:flutter/material.dart';

import 'main.dart' show PharmaLabApp;
import 'data/datasources/cart_store.dart';
import 'services/cart_service.dart';

/// Arranque explícito de demostración local. No inicializa Firebase ni es
/// una recuperación automática ante errores de autenticación.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  CartService.instance.attachStore(SqliteCartStore());
  runApp(const PharmaLabApp());
}
