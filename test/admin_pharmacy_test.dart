import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/models/admin_pharmacy.dart';
import 'package:proyecto_final_movil/models/app_user.dart';
import 'package:proyecto_final_movil/screens/administrador/admin_user_form_screen.dart';
import 'package:proyecto_final_movil/services/pharma_service.dart';

void main() {
  test(
    'perfil comercial prioriza farmacia y combina flags de forma conservadora',
    () {
      final record = AdminPharmacy.fromMaps(
        'FARM001',
        'uid',
        {
          'nombre': 'Nombre viejo',
          'estado': true,
          'tiene_deuda_vencida': true,
          'correo': 'client@example.test',
        },
        {
          'responsable': 'Responsable real',
          'nombre_farmacia': 'Comercial',
          'nit': '12345678',
          'telefono': '777',
          'direccion_fiscal': 'Av. Uno',
          'estado': false,
          'tiene_deuda_vencida': false,
        },
      );
      expect(record.profile.responsible, 'Responsable real');
      expect(record.profile.phone, '777');
      expect(record.profile.address, 'Av. Uno');
      expect(record.profile.nit, '12345678');
      expect(record.active, false);
      expect(record.hasDebt, true);
    },
  );

  final service = PharmaService.instance;
  Future<void> login(UserRole role) async {
    final user = service.users.firstWhere((u) => u.role == role);
    expect(
      await service.login(
        email: user.email,
        password: PharmaService.demoPassword,
      ),
      isNull,
    );
  }

  test(
    'administración demo separada, motivo obligatorio y sin cambiar NIT',
    () async {
      await login(UserRole.administrador);
      final client = service.users.firstWhere(
        (u) => u.role == UserRole.cliente,
      );
      final original = await service.loadAdminPharmacy(client);
      expect(
        await service.saveAdminPharmacy(
          original: original,
          profile: original.profile,
          active: true,
          hasDebt: true,
          reason: '',
        ),
        isNotNull,
      );
      expect(
        await service.saveAdminPharmacy(
          original: original,
          profile: original.profile.copyWith(
            commercialName: 'Comercial actualizada',
          ),
          active: true,
          hasDebt: true,
          reason: 'Revisión demo',
        ),
        isNull,
      );
      var updated = await service.loadAdminPharmacy(client);
      expect(updated.hasDebt, true);
      expect(updated.active, true);
      expect(updated.profile.nit, original.profile.nit);
      expect(updated.profile.commercialName, 'Comercial actualizada');
      expect(
        await service.saveAdminPharmacy(
          original: updated,
          profile: original.profile,
          active: original.active,
          hasDebt: original.hasDebt,
          reason: 'Restaurar fixture',
        ),
        isNull,
      );
      await service.logout();
      await login(UserRole.cliente);
      expect(
        await service.saveAdminPharmacy(
          original: original,
          profile: original.profile,
          active: true,
          hasDebt: false,
          reason: 'Intento cliente',
        ),
        isNotNull,
      );
      await service.logout();
    },
  );

  testWidgets(
    'formulario existente muestra farmacia y exige motivo antes de guardar',
    (tester) async {
      await login(UserRole.administrador);
      final client = service.users.firstWhere(
        (u) => u.role == UserRole.cliente,
      );
      final record = await service.loadAdminPharmacy(client);
      await tester.pumpWidget(
        MaterialApp(home: AdminUserFormScreen(user: client)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nombre comercial'), findsOneWidget);
      expect(find.text('NIT: ${record.profile.nit}'), findsOneWidget);
      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Deuda vencida'),
        250,
        scrollable: scrollable,
      );
      expect(find.text('Deuda vencida'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Guardar cambios'),
        250,
        scrollable: scrollable,
      );
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      expect(
        find.text('Ingresa un motivo de hasta 500 caracteres.'),
        findsOneWidget,
      );
      expect((await service.loadAdminPharmacy(client)).hasDebt, record.hasDebt);
      await tester.pumpWidget(const SizedBox());
      await service.logout();
    },
  );
}
