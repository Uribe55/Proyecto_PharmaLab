import 'package:cloud_firestore/cloud_firestore.dart';

/// Contrato de unidad comercial; el alias solo se admite al leer.
class FirestoreProductFields {
  static String unit(Map<String, dynamic> data) {
    for (final key in ['unidad_medida', 'unidadMedida']) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return '';
  }

  static Map<String, dynamic> update(Map<String, dynamic> fields) => {
    ...fields,
    'unidad_medida': unit(fields),
    'unidadMedida': FieldValue.delete(),
  };
}
