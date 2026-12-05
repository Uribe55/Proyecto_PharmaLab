import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/data/datasources/delivery_cache_store.dart';
import 'package:proyecto_final_movil/data/datasources/session_profile_store.dart';
import 'package:proyecto_final_movil/data/repositories/logistics_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

SessionProfile _profile({
  String uid = 'uid-rep',
  String role = 'repartidor',
  String employeeId = 'EMP001',
  DateTime? validatedAt,
}) => SessionProfile(
  uid: uid,
  role: role,
  name: 'María Repartidora',
  email: 'reparto@pharmalab.test',
  phone: '+591 700-00000',
  employeeId: employeeId,
  validatedAt: validatedAt ?? DateTime(2026, 12, 4, 9),
);

DeliveryRecord _delivery(String id, Map<String, dynamic> data) =>
    DeliveryRecord(id, data);

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('SessionProfile vigencia', () {
    final now = DateTime(2026, 12, 4, 12);

    test('acepta un repartidor validado hace menos de 72 horas', () {
      final profile = _profile(
        validatedAt: now.subtract(const Duration(hours: 71)),
      );
      expect(profile.isValidAt(now), isTrue);
    });

    test('rechaza un perfil con más de 72 horas', () {
      final profile = _profile(
        validatedAt: now.subtract(const Duration(hours: 72, minutes: 1)),
      );
      expect(profile.isValidAt(now), isFalse);
    });

    test('rechaza perfiles que no son de repartidor', () {
      expect(
        _profile(role: 'cliente', validatedAt: now).isValidAt(now),
        isFalse,
      );
      expect(
        _profile(role: 'vendedor', validatedAt: now).isValidAt(now),
        isFalse,
      );
    });

    test('rechaza un repartidor sin empleado asociado', () {
      expect(
        _profile(employeeId: '   ', validatedAt: now).isValidAt(now),
        isFalse,
      );
    });

    test('rechaza una fecha de validación futura', () {
      final profile = _profile(validatedAt: now.add(const Duration(hours: 1)));
      expect(profile.isValidAt(now), isFalse);
    });
  });

  group('SqliteSessionProfileStore', () {
    late SqliteSessionProfileStore store;

    setUp(() {
      store = SqliteSessionProfileStore(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
        singleInstance: false,
      );
    });

    test('guarda, lee y borra el perfil por UID', () async {
      final profile = _profile();
      await store.save(profile);

      final read = await store.read(profile.uid);
      expect(read, isNotNull);
      expect(read!.uid, profile.uid);
      expect(read.employeeId, 'EMP001');
      expect(read.role, 'repartidor');
      expect(read.validatedAt.millisecondsSinceEpoch,
          profile.validatedAt.millisecondsSinceEpoch);

      await store.delete(profile.uid);
      expect(await store.read(profile.uid), isNull);
    });

    test('no mezcla perfiles de UID distintos', () async {
      await store.save(_profile(uid: 'uid-a', employeeId: 'EMP-A'));
      await store.save(_profile(uid: 'uid-b', employeeId: 'EMP-B'));

      expect((await store.read('uid-a'))!.employeeId, 'EMP-A');
      expect((await store.read('uid-b'))!.employeeId, 'EMP-B');
      expect(await store.read('uid-c'), isNull);
    });

    test('reemplaza el perfil previo del mismo UID', () async {
      await store.save(_profile(employeeId: 'EMP-VIEJO'));
      await store.save(_profile(employeeId: 'EMP-NUEVO'));
      expect((await store.read('uid-rep'))!.employeeId, 'EMP-NUEVO');
    });
  });

  group('SqliteDeliveryCache', () {
    late SqliteDeliveryCache cache;

    setUp(() {
      cache = SqliteDeliveryCache(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
        singleInstance: false,
      );
    });

    test('guarda y recupera entregas convirtiendo Timestamp a texto', () async {
      await cache.replaceAll('uid-a', [
        _delivery('ENT001', {
          'pedido_numero': 'PED-2026-0001',
          'estado': 'en_ruta',
          'fecha': DateTime(2026, 12, 4, 10, 30),
          'detalle': [
            {'producto': 'Guantes', 'cantidad': 3},
          ],
        }),
      ]);

      final records = await cache.read('uid-a');
      expect(records, hasLength(1));
      expect(records.single.id, 'ENT001');
      expect(records.single.data['pedido_numero'], 'PED-2026-0001');
      expect(records.single.data['from_cache'], isTrue);
      expect(records.single.data['detalle'], isA<List<dynamic>>());
    });

    test('aísla las entregas por UID', () async {
      await cache.replaceAll('uid-a', [
        _delivery('ENT-A', {'estado': 'en_ruta'}),
      ]);
      await cache.replaceAll('uid-b', [
        _delivery('ENT-B', {'estado': 'entregado'}),
      ]);

      expect((await cache.read('uid-a')).single.id, 'ENT-A');
      expect((await cache.read('uid-b')).single.id, 'ENT-B');
      expect(await cache.read('uid-c'), isEmpty);
    });

    test('reemplaza el conjunto anterior y permite limpiar', () async {
      await cache.replaceAll('uid-a', [
        _delivery('ENT-1', {'estado': 'en_ruta'}),
        _delivery('ENT-2', {'estado': 'en_ruta'}),
      ]);
      await cache.replaceAll('uid-a', [
        _delivery('ENT-2', {'estado': 'entregado'}),
      ]);

      final records = await cache.read('uid-a');
      expect(records, hasLength(1));
      expect(records.single.id, 'ENT-2');
      expect(records.single.data['estado'], 'entregado');

      await cache.clear('uid-a');
      expect(await cache.read('uid-a'), isEmpty);
    });

    test('ignora filas corruptas sin perder el resto', () async {
      final path =
          '${Directory.systemTemp.path}/pharmalab_cache_'
          '${DateTime.now().microsecondsSinceEpoch}.db';
      final db = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) => SqliteDeliveryCache.createSchema(db),
        ),
      );
      await db.insert('cached_deliveries', {
        'uid': 'uid-a',
        'delivery_id': 'ENT-BUENA',
        'payload': '{"estado":"en_ruta"}',
        'updated_at': 0,
      });
      await db.insert('cached_deliveries', {
        'uid': 'uid-a',
        'delivery_id': 'ENT-CORRUPTA',
        'payload': 'no-es-json',
        'updated_at': 0,
      });
      await db.close();

      final corruptCache = SqliteDeliveryCache(
        factory: databaseFactoryFfi,
        path: path,
      );
      final records = await corruptCache.read('uid-a');
      expect(records, hasLength(1));
      expect(records.single.id, 'ENT-BUENA');
      await databaseFactoryFfi.deleteDatabase(path);
    });
  });
}
