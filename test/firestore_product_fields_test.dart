import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/data/mappers/firestore_product_fields.dart';

void main() {
  test('lee el campo oficial y conserva compatibilidad con el alias', () {
    expect(FirestoreProductFields.unit({'unidad_medida': 'Caja'}), 'Caja');
    expect(FirestoreProductFields.unit({'unidadMedida': 'Frasco'}), 'Frasco');
    expect(
      FirestoreProductFields.unit({
        'unidad_medida': 'Caja',
        'unidadMedida': 'Frasco',
      }),
      'Caja',
    );
    expect(
      FirestoreProductFields.unit({
        'unidad_medida': ' ',
        'unidadMedida': 'Frasco',
      }),
      'Frasco',
    );
  });

  test(
    'edición migra el valor y elimina el alias sin alterar otros campos',
    () {
      for (final fields in [
        {'unidadMedida': ' Caja ', 'precio': 12},
        {'unidad_medida': 'Caja', 'unidadMedida': 'Frasco', 'precio': 12},
        {'unidad_medida': 'Caja', 'precio': 12},
      ]) {
        final update = FirestoreProductFields.update(fields);
        expect(update['unidad_medida'], 'Caja');
        expect(update['unidadMedida'], FieldValue.delete());
        expect(update['precio'], 12);
      }
    },
  );
}
