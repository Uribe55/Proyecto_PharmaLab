import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/screens/administrador/admin_shell.dart';
import 'package:proyecto_final_movil/screens/cliente_farmacia/client_shell.dart';
import 'package:proyecto_final_movil/screens/repartidor/driver_shell.dart';
import 'package:proyecto_final_movil/screens/vendedor/seller_shell.dart';
import 'package:proyecto_final_movil/services/pharma_service.dart';
import 'package:proyecto_final_movil/theme/app_theme.dart';

void main() {
  const shells = <String, Widget>{
    'cliente': ClientShell(),
    'vendedor': SellerShell(),
    'repartidor': DriverShell(),
    'administrador': AdminShell(),
  };
  for (final width in [320.0, 360.0, 390.0, 430.0]) {
    for (final scale in [1.0, 1.6, 2.0]) {
      for (final role in shells.entries) {
        testWidgets(
          '${role.key} conserva destinos a $width px y texto $scale×',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = Size(width, 844);
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );

            final session = PharmaService.instance;
            addTearDown(session.logout);
            final user = PharmaService.demoUsers.firstWhere(
              (user) => user.role.name == role.key,
            );
            await session.login(
              email: user.email,
              password: PharmaService.demoPassword,
            );
            await tester.pumpWidget(
              MaterialApp(theme: AppTheme.lightTheme, home: role.value),
            );
            await tester.pumpAndSettle();

            final navigation = find.byType(NavigationBar);
            final count = tester
                .widget<NavigationBar>(navigation)
                .destinations
                .length;
            for (var index = 1; index < count; index++) {
              final destination = find.byType(NavigationDestination).at(index);
              final size = tester.getSize(destination);
              expect(size.width, greaterThanOrEqualTo(48));
              expect(size.height, greaterThanOrEqualTo(48));
              await tester.tap(destination);
              await tester.pumpAndSettle();
              expect(
                tester.widget<NavigationBar>(navigation).selectedIndex,
                index,
              );
            }
            await tester.tap(find.byType(NavigationDestination).first);
            await tester.pumpAndSettle();
            expect(tester.widget<NavigationBar>(navigation).selectedIndex, 0);
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox());
          },
        );
      }
    }
  }

  test('Contraste de texto normal en acciones y estados principales', () {
    double contrast(Color foreground, Color background) {
      final first = foreground.computeLuminance();
      final second = background.computeLuminance();
      return first >= second
          ? (first + .05) / (second + .05)
          : (second + .05) / (first + .05);
    }

    for (final (text, background) in const [
      (Colors.white, AppColors.primary),
      (AppColors.ink, AppColors.surface),
      (AppColors.muted, AppColors.background),
      (AppColors.primaryDark, AppColors.mint),
      (AppColors.pendingText, AppColors.pendingBackground),
      (AppColors.successText, AppColors.successBackground),
      (AppColors.danger, AppColors.dangerBackground),
    ]) {
      expect(contrast(text, background), greaterThanOrEqualTo(4.5));
    }
  });
}
