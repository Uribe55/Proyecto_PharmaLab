import 'package:flutter_test/flutter_test.dart';

import 'package:proyecto_final_movil/domain/inventory_policy.dart';

void main() {
  test(
    'IDs respetan el formato existente y crecen más allá de tres dígitos',
    () {
      expect(inventoryId('PROD', 11), 'PROD011');
      expect(inventoryId('CAT', 0), 'CAT000');
      expect(inventoryId('LOTE', 1000), 'LOTE1000');
      expect(() => inventoryId('PROD', -1), throwsArgumentError);
      expect(() => inventoryId('OTRO', 1), throwsArgumentError);
      expect(() => inventoryId('PROD', 1000000000), throwsArgumentError);
    },
  );
  test('duplicados de categorías ignoran tildes, espacios y mayúsculas', () {
    expect(
      normalizeInventoryName('  INSUMOS   CLÍNICOS '),
      normalizeInventoryName('Insumos clínicos'),
    );
  });
}
