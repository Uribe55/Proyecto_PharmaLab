import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/admin_pharmacy.dart';
import '../../models/pharmacy.dart';

/// Administración real. La simulación de deuda no utiliza este repositorio.
class AdminPharmacyRepository {
  AdminPharmacyRepository(this.db, {required this.adminUid});
  final FirebaseFirestore db;
  final String adminUid;

  Future<AdminPharmacy> load(String uid) async {
    final user = await db
        .doc('usuarios/$uid')
        .get(const GetOptions(source: Source.server));
    final farms = await db
        .collection('farmacia_cliente')
        .where('usuario_id', isEqualTo: uid)
        .limit(2)
        .get(const GetOptions(source: Source.server));
    if (user.data()?['rol'] != 'cliente' || farms.docs.length != 1) {
      throw StateError(
        'El cliente debe tener exactamente una farmacia vinculada.',
      );
    }
    final farm = farms.docs.single;
    return AdminPharmacy.fromMaps(farm.id, uid, user.data()!, farm.data());
  }

  Future<void> save({
    required AdminPharmacy original,
    required PharmacyProfile profile,
    required bool active,
    required bool hasDebt,
    required String reason,
  }) async {
    if ([
          profile.commercialName,
          profile.responsible,
          profile.phone,
          profile.address,
          reason,
        ].any((text) => text.trim().isEmpty) ||
        reason.trim().length > 500) {
      throw StateError('Completa los datos comerciales y el motivo.');
    }
    final farmRef = db.doc('farmacia_cliente/${original.id}');
    final userRef = db.doc('usuarios/${original.userId}');
    // Se conserva el ID del evento en los reintentos de la transacción.
    final event = farmRef.collection('historial_comercial').doc();
    await db.runTransaction((tx) async {
      final admin = await tx.get(db.doc('usuarios/$adminUid'));
      final user = await tx.get(userRef);
      final farm = await tx.get(farmRef);
      if (admin.data()?['rol'] != 'administrador' ||
          admin.data()?['estado'] != true ||
          user.data()?['rol'] != 'cliente' ||
          farm.data()?['usuario_id'] != original.userId) {
        throw StateError('Administrador o vínculo de farmacia no válido.');
      }
      final beforeUser = user.data()!, beforeFarm = farm.data()!;
      // No sobrescribir una edición ajena ocurrida desde la apertura del form.
      final current = AdminPharmacy.fromMaps(
        original.id,
        original.userId,
        beforeUser,
        beforeFarm,
      );
      if (current.active != original.active ||
          current.hasDebt != original.hasDebt ||
          current.profile.commercialName != original.profile.commercialName ||
          current.profile.responsible != original.profile.responsible ||
          current.profile.phone != original.profile.phone ||
          current.profile.address != original.profile.address ||
          current.profile.nit != original.profile.nit) {
        throw StateError(
          'La farmacia cambió. Vuelve a abrirla antes de guardar.',
        );
      }
      tx.update(userRef, {
        'nombre': profile.responsible.trim(),
        'telefono': profile.phone.trim(),
        'direccion': profile.address.trim(),
        'estado': active,
        'tiene_deuda_vencida': hasDebt,
        'ultimo_cambio_comercial': {
          'farmacia_id': original.id,
          'evento_id': event.id,
        },
      });
      tx.update(farmRef, {
        'nombre_farmacia': profile.commercialName.trim(),
        'responsable': profile.responsible.trim(),
        'telefono': profile.phone.trim(),
        'direccion_fiscal': profile.address.trim(),
        'estado': active,
        'tiene_deuda_vencida': hasDebt,
      });
      tx.set(event, {
        'usuario_id': original.userId,
        'administrador_uid': adminUid,
        'motivo': reason.trim(),
        'fecha': FieldValue.serverTimestamp(),
        'usuario_anterior': {
          'estado': beforeUser['estado'],
          'tiene_deuda_vencida': beforeUser['tiene_deuda_vencida'] == true,
        },
        'farmacia_anterior': {
          'estado': beforeFarm['estado'],
          'tiene_deuda_vencida': beforeFarm['tiene_deuda_vencida'] == true,
        },
        'nuevo': {'estado': active, 'tiene_deuda_vencida': hasDebt},
      });
    });
  }
}
