import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/models/app_user.dart';
import 'package:proyecto_final_movil/models/employee.dart';
import 'package:proyecto_final_movil/models/product.dart';
import 'package:proyecto_final_movil/services/pharma_service.dart';

void main() {
  test('Correos institucionales para los tres roles y nombres con acentos', () {
    expect(
      AppUser.employeeEmail('Lucas Jimenez', UserRole.vendedor),
      'lucasj@ven.pharma.com',
    );
    expect(
      AppUser.employeeEmail('Lucas Jimenez', UserRole.repartidor),
      'lucasj@rep.pharma.com',
    );
    expect(
      AppUser.employeeEmail('Lucas Jimenez', UserRole.administrador),
      'lucasj@admin.pharma.com',
    );
    expect(
      AppUser.employeeEmail('Álvaro Ñúñez', UserRole.vendedor),
      'alvaron@ven.pharma.com',
    );
    expect(
      EmployeePosition.fromCargo('Administrador'),
      EmployeePosition.administrador,
    );
  });

  test(
    'Alta conserva detalles y exige vencimiento para stock perecedero',
    () async {
      final service = PharmaService.instance;
      final admin = service.users.firstWhere(
        (user) => user.role == UserRole.administrador,
      );
      expect(
        await service.login(
          email: admin.email,
          password: PharmaService.demoPassword,
        ),
        isNull,
      );
      final error = await service.createProduct(
        name: 'Medicamento con lote',
        brand: 'Prueba',
        presentation: 'Caja',
        category: ProductCategory.insumosClinicos,
        price: 10,
        stock: 5,
        requiresExpiry: true,
      );
      expect(error, contains('vencimiento'));
      expect(
        await service.createProduct(
          name: 'Producto completo',
          brand: 'Prueba',
          presentation: 'Caja',
          category: ProductCategory.insumosClinicos,
          price: 10,
          stock: 5,
          code: 'TEST-01',
          concentration: '500 mg',
          material: 'Nitrilo',
          size: 'M',
          unitsPerPackage: 20,
          unitOfMeasure: 'Caja',
        ),
        isNull,
      );
      final product = service.products.firstWhere((p) => p.code == 'TEST-01');
      expect(product.concentration, '500 mg');
      expect(product.material, 'Nitrilo');
      expect(product.size, 'M');
      expect(product.unitsPerPackage, 20);
      expect(product.stock, 5);
    },
  );
}
