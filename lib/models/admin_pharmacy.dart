import 'pharmacy.dart';

/// Vista administrativa del vínculo existente, sin crear otra cuenta.
class AdminPharmacy {
  const AdminPharmacy({
    required this.id,
    required this.userId,
    required this.profile,
    required this.active,
    required this.hasDebt,
  });

  final String id, userId;
  final PharmacyProfile profile;
  final bool active, hasDebt;

  factory AdminPharmacy.fromMaps(
    String id,
    String uid,
    Map<String, dynamic> user,
    Map<String, dynamic> farm,
  ) => AdminPharmacy(
    id: id,
    userId: uid,
    profile: PharmacyProfile(
      commercialName: (farm['nombre_farmacia'] ?? '').toString(),
      nit: (farm['nit'] ?? '').toString(),
      responsible: (farm['responsable'] ?? user['nombre'] ?? '').toString(),
      phone: (farm['telefono'] ?? user['telefono'] ?? '').toString(),
      address: (farm['direccion_fiscal'] ?? user['direccion'] ?? '').toString(),
      email: (user['correo'] ?? user['email'] ?? '').toString(),
    ),
    active: user['estado'] == true && farm['estado'] == true,
    hasDebt:
        user['tiene_deuda_vencida'] == true ||
        farm['tiene_deuda_vencida'] == true,
  );
}
