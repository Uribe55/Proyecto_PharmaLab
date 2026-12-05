import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/models/dashboard_models.dart';
import 'package:proyecto_final_movil/services/pharma_service.dart';
import 'package:proyecto_final_movil/widgets/dashboard/real_orders_csv_export_button.dart';

void main() {
  testWidgets('CSV real se oculta con sesión de demostración', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final service = PharmaService.instance;
    addTearDown(() async {
      debugDefaultTargetPlatformOverride = null;
      await service.logout();
    });

    final admin = PharmaService.demoUsers.firstWhere(
      (user) => user.role.name == 'administrador',
    );
    await service.login(
      email: admin.email,
      password: PharmaService.demoPassword,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RealOrdersCsvExportButton(
            orders: const [],
            period: DateRange(
              start: DateTime(2026, 12, 1),
              end: DateTime(2026, 12, 5),
            ),
            origin: DashboardOrigin.firestore,
            loading: false,
          ),
        ),
      ),
    );
    expect(find.text('Exportar pedidos (CSV)'), findsNothing);
  });
}
