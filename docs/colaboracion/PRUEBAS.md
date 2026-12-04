# Pruebas y evidencia

## Línea base reportada

Última validación anterior a la preparación documental: `flutter analyze` sin observaciones y `flutter test` con 224 aprobadas. Adicionales: 10 pruebas de reglas de inventario/historial y 13 de variante Render/inventario backend, todas aprobadas. El total 23 corresponde a esas ejecuciones, no a toda la suite del servidor ni a 23 escenarios de producción.

El usuario confirmó desde teléfono con Firebase real las operaciones detalladas como PROD en [PROGRESO](PROGRESO.md). No se volvieron a ejecutar aquí. Esta tarea solo cambia documentación y valida su consistencia; no atribuirle una nueva ejecución de las suites.

## Flutter

```powershell
flutter pub get
flutter analyze
flutter test
```

Pruebas dirigidas para las correcciones preservadas:

```powershell
flutter test test/firestore_product_fields_test.dart test/admin_product_fields_test.dart test/client_order_history_test.dart
```

Muchas pruebas Flutter usan modo demo sin Firebase; no certifican índices remotos, reglas publicadas, entrega de FCM ni persistencia del proceso Android.

## Reglas y backend: exclusivamente emuladores

Requiere Firebase CLI, Java compatible con el emulador instalado y Node 22. Dos terminales, raíz del repositorio en ambas. No ejecutar estos comandos con proyecto real ni cargar una exportación real. Los tests de reglas limpian sus proyectos demo.

Terminal 1, Firestore de pruebas aislado (puerto 8085 libre):

```powershell
$env:JAVA_TOOL_OPTIONS='-Duser.language=en -Duser.country=US'
firebase.cmd emulators:start --only firestore --config firebase.logistics-test.json --project demo-pharmalab
```

La configuración Java evita el fallo de recursos de locale `es_BO` observado en la validación anterior. Esperar que Firestore esté listo.

Terminal 2:

```powershell
cd functions
npm.cmd ci
$env:FIRESTORE_EMULATOR_HOST='127.0.0.1:8085'
node --test --test-concurrency=1 test/admin_inventory.rules.cjs test/client_tracking.rules.cjs
$env:INVENTORY_RENDER='1'
node --test --test-concurrency=1 test/admin_inventory.rules.cjs test/inventory.test.js
Remove-Item Env:INVENTORY_RENDER
Remove-Item Env:FIRESTORE_EMULATOR_HOST
```

Resultados base: 10 y 13 aprobadas. Denegaciones esperadas aparecen en logs porque se prueban rechazos. Detener la terminal 1 con Ctrl+C al terminar. No ejecutar suites que limpian datos concurrentemente sobre el mismo proyecto demo.

Otras suites `functions/test/*.test.js` pueden exigir Auth y Firestore simultáneamente y datos/emuladores específicos. Leer sus guardas antes de ejecutarlas; no lanzar `npm test` contra credenciales reales. `firebase.emulator.json` configura Auth 9099, Firestore 8080 y Functions 5001. Las pruebas de reglas anteriores exigen 8085; no mezclar puertos ni asumir que todos los tests comparten configuración. Entradas Flutter de emulador disponibles bajo `lib/`; elegir la existente tras comprobar su host/puerto, no modificar `main.dart` para apuntar producción por accidente.

## Validación física autorizada

```powershell
flutter devices
flutter run -d <ID_DEL_TELEFONO> -t lib/main.dart
```

Este arranque usa Firebase real; requiere una sesión de prueba autorizada y conservar la URL Render aprobada mediante `--dart-define=PHARMALAB_API_URL=...` si se utiliza. No ejecutar escrituras reales por iniciativa del agente. El índice ya fue creado manualmente y verificado: no volver a desplegarlo para probar el historial.

Pruebas pendientes por plan: reinicio de app, cierre/cambio de sesión, aislamiento de carrito/cola por UID, pérdida de conexión y recuperación, idempotencia tras resultado incierto, compra múltiple, cancelación y restitución única, cuatro roles, pantalla pequeña, rendimiento, release. Inspeccionar y probar lo existente antes de decidir qué implementar.

## Registro obligatorio

Anotar fecha, SHA, comando, entorno/proyecto, rol, resultado, limitaciones y evidencia sin datos privados en la fila propia de PROGRESO. Una captura o lectura remota no demuestra transacción correcta; una suite emulada no demuestra funcionamiento remoto. Para correcciones documentales, verificar enlaces, rutas y diff sin ejecutar suites ajenas al cambio.
