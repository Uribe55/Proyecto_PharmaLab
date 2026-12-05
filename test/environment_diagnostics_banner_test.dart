import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/widgets/environment_diagnostics_banner.dart';

void main() {
  for (final environment in DiagnosticsEnvironment.values) {
    testWidgets('Visibilidad del banner para ${environment.name}', (
      tester,
    ) async {
      Future<void> show({bool signedIn = true, bool enabled = true}) =>
          tester.pumpWidget(
            MaterialApp(
              home: EnvironmentDiagnosticsBanner(
                environment: environment,
                signedIn: signedIn,
                enabled: enabled,
              ),
            ),
          );

      await show();
      final visible = environment != DiagnosticsEnvironment.production;
      expect(
        find.byIcon(Icons.info_outline),
        visible ? findsOneWidget : findsNothing,
      );
      await show(signedIn: false);
      expect(find.byIcon(Icons.info_outline), findsNothing);
      await show(enabled: false);
      expect(find.byIcon(Icons.info_outline), findsNothing);
    });
  }
}
