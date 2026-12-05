import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/main.dart';
import 'package:proyecto_final_movil/models/app_user.dart';
import 'package:proyecto_final_movil/screens/role_home.dart';
import 'package:proyecto_final_movil/services/firebase_environment.dart';
import 'package:proyecto_final_movil/services/pharma_service.dart';

void main() {
  for (final role in UserRole.values) {
    testWidgets(
      '${role.name}: sin franja técnica, DEBUG ni espacio reservado',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final service = PharmaService.instance;
        final user = service.users.firstWhere((user) => user.role == role);
        expect(
          await service.login(
            email: user.email,
            password: PharmaService.demoPassword,
          ),
          isNull,
        );
        await tester.pumpWidget(const PharmaLabApp());
        await tester.pumpAndSettle();
        final navigator = tester.state<NavigatorState>(
          find.byType(Navigator).first,
        );
        navigator.pushReplacement(
          MaterialPageRoute<void>(builder: (_) => homeForRole(role)),
        );
        await tester.pumpAndSettle();

        expect(find.text(FirebaseEnvironment.modeLabel), findsNothing);
        expect(find.byType(CheckedModeBanner), findsNothing);
        final app = tester.widget<MaterialApp>(find.byType(MaterialApp).first);
        expect(app.debugShowCheckedModeBanner, isFalse);
        final viewport = tester.getRect(
          find.byKey(const ValueKey('app-navigator')),
        );
        expect(viewport.top, 0);
        expect(viewport.height, 844);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox());
        await service.logout();
      },
    );
  }
}
