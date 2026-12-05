import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/services/push_service.dart';

void main() {
  testWidgets(
    'FCM comparte el arranque concurrente y permite reintentar un fallo',
    (tester) async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      const channel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      final messenger = tester.binding.defaultBinaryMessenger;
      final push = PushService.instance;
      var attempts = 0;
      push.dispose();
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'initialize') {
          attempts++;
          throw PlatformException(code: 'temporary_failure');
        }
        return null;
      });
      addTearDown(() {
        push.dispose();
        messenger.setMockMethodCallHandler(channel, null);
      });
      final first = push.initialize();
      final concurrent = push.initialize();
      expect(identical(first, concurrent), isTrue);
      await Future.wait([first, concurrent]);
      expect(attempts, 1);
      await push.initialize();
      expect(attempts, 2);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
