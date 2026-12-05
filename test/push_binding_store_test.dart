import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/data/datasources/push_binding_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory directory;
  late PushBindingStore store;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('pharmalab-push-');
    store = PushBindingStore(
      factory: databaseFactoryFfi,
      path: '${directory.path}/push.db',
      singleInstance: false,
    );
  });

  tearDown(() async {
    await store.close();
    await directory.delete(recursive: true);
  });

  test('sin sesión registrada no hay UID vinculado', () async {
    expect(await store.read(), isNull);
  });

  test('guarda y recupera el UID activo', () async {
    await store.save('uid-1');
    expect(await store.read(), 'uid-1');
  });

  test('el cambio de cuenta reemplaza el vínculo anterior', () async {
    await store.save('uid-1');
    await store.save('uid-2');
    expect(await store.read(), 'uid-2');
  });

  test('el cierre de sesión borra el vínculo', () async {
    await store.save('uid-1');
    await store.save(null);
    expect(await store.read(), isNull);
    await store.save('   ');
    expect(await store.read(), isNull);
  });
}
