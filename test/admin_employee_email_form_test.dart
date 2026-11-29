import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/models/employee.dart';
import 'package:proyecto_final_movil/screens/administrador/admin_employee_form_screen.dart';
import 'package:proyecto_final_movil/services/employee_repository.dart';

// Esta prueba solo captura datos: no crea cuentas ni se conecta a Firebase.
class _UnusedRepository implements EmployeeRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('El correo cambia con nombre, apellido y rol al registrar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AdminEmployeeFormScreen(repository: _UnusedRepository()),
      ),
    );
    await tester.enterText(find.byType(TextFormField).at(0), 'Lucas');
    await tester.enterText(find.byType(TextFormField).at(1), 'Jimenez');
    final email = tester.widget<TextFormField>(
      find.byType(TextFormField).at(2),
    );
    expect(email.controller!.text, 'lucasj@ven.pharma.com');
    expect(email.enabled, isFalse);
    final scrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Repartidor'),
      200,
      scrollable: scrollable,
    );
    await tester.ensureVisible(find.text('Repartidor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Repartidor'));
    await tester.pump();
    expect(email.controller!.text, 'lucasj@rep.pharma.com');
    await tester.scrollUntilVisible(
      find.text('Administrador'),
      100,
      scrollable: scrollable,
    );
    await tester.ensureVisible(find.text('Administrador'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Administrador'));
    await tester.pump();
    expect(email.controller!.text, 'lucasj@admin.pharma.com');
  });

  testWidgets('Editar el nombre conserva el correo de una cuenta existente', (
    tester,
  ) async {
    const employee = Employee(
      id: 'EMP001',
      nombre: 'Lucas',
      apellido: 'Jimenez',
      cargo: EmployeePosition.vendedor,
      telefono: '70000000',
      estado: true,
      usuarioId: 'uid-lucas',
      correo: 'cuenta.existente@pharma.com',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: AdminEmployeeFormScreen(
          repository: _UnusedRepository(),
          employee: employee,
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField).first, 'Luis');
    final email = tester.widget<TextFormField>(
      find.byType(TextFormField).at(2),
    );
    expect(email.controller!.text, 'cuenta.existente@pharma.com');
  });
}
