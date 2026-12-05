import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/theme/app_theme.dart';
import 'package:proyecto_final_movil/widgets/app_text_field.dart';

void main() {
  testWidgets(
    'El formulario anuncia etiquetas, permite avanzar y muestra el error',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final name = TextEditingController();
      final phone = TextEditingController();
      addTearDown(name.dispose);
      addTearDown(phone.dispose);
      final form = GlobalKey<FormState>();
      const error =
          'Ingresa el nombre completo de la persona responsable de este establecimiento.';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AppTextField(
                    label: 'Nombre',
                    isRequired: true,
                    hint: 'Nombre y apellido',
                    controller: name,
                    textInputAction: TextInputAction.next,
                    validator: (value) =>
                        value?.isNotEmpty == true ? null : error,
                  ),
                  AppTextField(
                    label: 'Teléfono',
                    hint: 'Número',
                    controller: phone,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final fields = find.byType(EditableText);
      expect(
        tester.getSemantics(fields.first).label,
        contains('Nombre, obligatorio'),
      );
      expect(tester.getSemantics(fields.last).label, contains('Teléfono'));

      await tester.tap(fields.first);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(
        tester.widget<EditableText>(fields.last).focusNode.hasFocus,
        isTrue,
      );

      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      expect(form.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text(error), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
