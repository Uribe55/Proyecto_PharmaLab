import 'package:flutter/material.dart';

import 'main.dart' show PharmaLabApp;
import 'data/datasources/cart_store.dart';
import 'data/datasources/offline_action_store.dart';
import 'data/datasources/session_profile_store.dart';
import 'services/cart_service.dart';
import 'services/connectivity_monitor.dart';
import 'services/firebase_environment.dart';
import 'services/pharma_service.dart';
import 'services/sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const host = String.fromEnvironment(
    'EMULATOR_HOST',
    defaultValue: '10.0.2.2',
  );
  await FirebaseEnvironment.initializeEmulators(host);
  CartService.instance.attachStore(SqliteCartStore());
  PharmaService.instance.attachProfileStore(SqliteSessionProfileStore());
  SyncService.instance.attachDurable(
    store: SqliteOfflineActionStore(),
    runner: SyncService.instance.runRemoteAction,
    sessionValidator: () => PharmaService.instance.revalidateSession(),
  );
  await ConnectivityMonitor().start();
  runApp(const PharmaLabApp());
}
