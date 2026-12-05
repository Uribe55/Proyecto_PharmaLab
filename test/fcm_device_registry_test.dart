import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/services/fcm_device_registry.dart';

void main() {
  test('cada cuenta tiene un documento FCM distinto en la misma instalación', () {
    expect(FcmDeviceRegistry.documentId('FID', 'uid-a'), 'FID__uid-a');
    expect(FcmDeviceRegistry.documentId('FID', 'uid-b'), 'FID__uid-b');
    expect(
      FcmDeviceRegistry.documentId('FID', 'uid-a'),
      isNot(FcmDeviceRegistry.documentId('FID', 'uid-b')),
    );
  });
}
