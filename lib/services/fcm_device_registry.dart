import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'firebase_environment.dart';

/// Registra la instalación FCM activa y su vínculo exclusivo con una cuenta.
///
/// El documento usa el FID como identificador. Al cambiar de usuario se
/// desactiva el vínculo anterior antes de registrar el nuevo. El backend solo
/// consulta documentos con `activo == true`, por lo que una instalación nunca
/// queda asociada a dos cuentas a la vez.
class FcmDeviceRegistry {
  FcmDeviceRegistry({FirebaseFirestore? firestore}) : _provided = firestore;

  final FirebaseFirestore? _provided;

  /// Se resuelve solo al registrar o desactivar, para que las pruebas de
  /// widgets sin Firebase puedan crear el servicio sin inicializar la app.
  FirebaseFirestore get _db => _provided ?? FirebaseEnvironment.firestore;

  CollectionReference<Map<String, dynamic>> get _devices =>
      _db.collection('dispositivos_fcm');

  /// Identificador estable por instalación y cuenta.
  ///
  /// El documento principal usa el FID como ID y se conserva por
  /// compatibilidad con emisores anteriores. Este identificador compuesto
  /// evita que una cuenta no pueda registrarse cuando otra cuenta cerró
  /// sesión sin Internet y su documento principal sigue activo.
  @visibleForTesting
  static String documentId(String fid, String uid) => '${fid}__$uid';

  Future<void> bind({required String fid, required String uid}) async {
    if (fid.trim().isEmpty || uid.trim().isEmpty) return;
    final legacy = {
      'uid': uid,
      'activo': true,
      'plataforma': _platform,
      'actualizado': FieldValue.serverTimestamp(),
    };
    try {
      // Documento histórico (ID = FID). Si pertenece a otra cuenta activa, la
      // regla lo rechaza y el documento compuesto siguiente asume el registro.
      await _devices.doc(fid).set(legacy);
    } catch (error) {
      debugPrint(
        'No se pudo actualizar la instalación FCM histórica: '
        '${error.runtimeType}',
      );
    }
    try {
      await _devices.doc(documentId(fid, uid)).set({...legacy, 'fid': fid});
    } catch (error) {
      final code = error is FirebaseException ? error.code : error.runtimeType;
      debugPrint('No se pudo registrar la instalación FCM: $code');
    }
  }

  Future<void> unbind({required String fid, required String uid}) async {
    if (fid.trim().isEmpty || uid.trim().isEmpty) return;
    await _deactivate(_devices.doc(fid), uid);
    await _deactivate(_devices.doc(documentId(fid, uid)), uid);
  }

  Future<void> _deactivate(
    DocumentReference<Map<String, dynamic>> reference,
    String uid,
  ) async {
    try {
      await _db.runTransaction((transaction) async {
        final snapshot = await transaction.get(reference);
        if (!snapshot.exists || snapshot.get('uid') != uid) return;
        transaction.update(reference, {
          'activo': false,
          'actualizado': FieldValue.serverTimestamp(),
        });
      });
    } catch (error) {
      debugPrint(
        'No se pudo desactivar la instalación FCM: '
        '${error.runtimeType}',
      );
    }
  }

  static String get _platform {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.windows => 'windows',
      TargetPlatform.linux => 'linux',
      TargetPlatform.fuchsia => 'fuchsia',
    };
  }
}
