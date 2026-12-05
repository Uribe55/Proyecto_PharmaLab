import 'package:flutter/widgets.dart';

import '../models/app_user.dart';
import 'administrador/admin_shell.dart';
import 'cliente_farmacia/client_shell.dart';
import 'repartidor/driver_shell.dart';
import 'vendedor/seller_shell.dart';

/// Punto único que decide la pantalla principal según el rol autenticado.
Widget homeForRole(UserRole role) => switch (role) {
  UserRole.cliente => const ClientShell(),
  UserRole.vendedor => const SellerShell(),
  UserRole.repartidor => const DriverShell(),
  UserRole.administrador => const AdminShell(),
};
