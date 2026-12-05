import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/services/firebase_environment.dart';

void main() {
  group('Bloqueo de Spark directo', () {
    test('bloquea Render sin API ni autorización explícita', () {
      expect(
        FirebaseEnvironment.sparkDirectBlockedFor(
          deployment: 'render',
          externalOrders: false,
          allowSpark: false,
        ),
        isTrue,
      );
    });

    test('permite Render cuando la API está configurada', () {
      expect(
        FirebaseEnvironment.sparkDirectBlockedFor(
          deployment: 'render',
          externalOrders: true,
          allowSpark: false,
        ),
        isFalse,
      );
    });

    test('permite Spark solo con autorización explícita', () {
      expect(
        FirebaseEnvironment.sparkDirectBlockedFor(
          deployment: 'render',
          externalOrders: false,
          allowSpark: true,
        ),
        isFalse,
      );
    });

    test('no bloquea despliegues que no declaran Render', () {
      expect(
        FirebaseEnvironment.sparkDirectBlockedFor(
          deployment: 'spark',
          externalOrders: false,
          allowSpark: false,
        ),
        isFalse,
      );
      expect(
        FirebaseEnvironment.sparkDirectBlockedFor(
          deployment: '',
          externalOrders: false,
          allowSpark: false,
        ),
        isFalse,
      );
    });
  });

  group('Advertencia de Spark sin confirmar', () {
    test('advierte cuando se usaría Spark sin autorización', () {
      expect(
        FirebaseEnvironment.sparkDirectUnconfirmedFor(
          emulatorOrders: false,
          externalOrders: false,
          allowSpark: false,
        ),
        isTrue,
      );
    });

    test('no advierte con emulador, Render o autorización', () {
      expect(
        FirebaseEnvironment.sparkDirectUnconfirmedFor(
          emulatorOrders: true,
          externalOrders: false,
          allowSpark: false,
        ),
        isFalse,
      );
      expect(
        FirebaseEnvironment.sparkDirectUnconfirmedFor(
          emulatorOrders: false,
          externalOrders: true,
          allowSpark: false,
        ),
        isFalse,
      );
      expect(
        FirebaseEnvironment.sparkDirectUnconfirmedFor(
          emulatorOrders: false,
          externalOrders: false,
          allowSpark: true,
        ),
        isFalse,
      );
    });
  });

  test('Por defecto el modo es Spark y conserva su diagnóstico interno', () {
    expect(FirebaseEnvironment.mode, ExecutionMode.spark);
    expect(FirebaseEnvironment.modeLabel, contains('Spark'));
    expect(FirebaseEnvironment.sparkDirectBlocked, isFalse);
  });
}
