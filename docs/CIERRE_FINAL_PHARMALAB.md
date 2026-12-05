# Cierre final de PharmaLab — 05/12/2026

## Corrección FCM posterior al cierre (05/12/2026)

Estado vigente: 630 pruebas aprobadas (379 Flutter y 251 backend/reglas),
0 fallidas; analyze limpio y npm audit --omit=dev sin vulnerabilidades.
El runner reporta 0 omitidas; 1 callable queda excluido por requerir Functions.
Dos teléfonos con sesión activa: outbox sin_dispositivos revela ausencia de
registro del destinatario, no entrega efectiva. Corregido opt-in FID Android,
reintento de registro al resumir y distribución durable a vendedores activos.
Aprobación al cliente conservada. Sin cambios visuales, reglas o inventario.
Guía: [FCM_CORRECCION_Y_PRUEBA.txt](FCM_CORRECCION_Y_PRUEBA.txt).
APK corregido generado: build/app/outputs/flutter-apk/app-release.apk,
83.911.987 bytes; firma debug existente válida; FID=true y configuración
Render/Firebase verificados en tres ABI. SHA-256:
11E8E794495FE89CBA4DCA7CA1EB625693A56FEE03051D4BCFE459812FF18B3D.
Instalación en ambos equipos y despliegue del
backend Render requieren completar los pasos autorizados; entrega física
pendiente. No se hizo commit, push, despliegue ni modificación de Firebase real.
Los resultados y hash del APK de integración que siguen son históricos.


## Integración final de diseño: estado vigente

**Esta sección prevalece sobre el cierre previo documentado más abajo.**
Usuario autoriza respaldos y commits locales para integrar diseño; no autoriza
push, publicación de reglas, despliegues Render ni datos reales.

Ramas y conservación:

- Main previo: `23d783f`; estado local completo preservado en `87b74cd`.
- Diseño: `origin/feature/diseno-ui`, `b8c6901`, 83 archivos; commit y pertenencia
  comprobados después de `git fetch origin`.
- Estabilidad `0425ab7` y funcionalidades `ba67786` ya estaban integradas en main;
  comprobado por ascendencia, sin fusiones repetidas.
- Respaldo local: `.firebase/integration-backup-20261205/working-tree.patch`,
  `local-files.zip`, `history.bundle` y `snapshot.bundle`. Ramas locales de
  respaldo del main previo y del cierre preservado; no hubo descartes.

Dos conflictos Git resueltos combinando contratos:

1. `lib/widgets/app_header.dart`: encabezados/avatares del diseño y campana FCM
   de funcionalidades.
2. `lib/widgets/delivery_card.dart`: resumen/modal, accesibilidad y estados del
   diseño, conservando parámetro y visualización de pendientes, reintentos y
   conflictos de sincronización, acciones y estados heredados.

Conservado del diseñador: pantallas de cuatro roles, tarjetas, formularios,
navegación, KPI, accesibilidad, fotos/SVG, Salbutamol, icono/splash Android/iOS,
CSV y documentación. El componente de diagnóstico permanece desconectado:
no se reintroduce franja técnica en main; DEBUG sigue desactivado.

Conservado de estabilidad: Auth, empleados simplificados, farmacias/deuda,
auditoría, correlativos, inventario, FEFO, cancelación/restitución, reglas Spark
y Render, índice y backend. Del integrante de funcionalidades: SQLite, sesión,
carrito, offline, cola/conflictos, FCM, PDF e historial. Diferencia contra el
snapshot preservado vacía en servicios/datos/dominio, backend, reglas/índices,
pubspec/lock, main y configuraciones Gradle de firma/rutas.

Corrección funcional localizada: el CSV remoto reconvertía fechas que
DashboardRepository ya normalizó a hora Bolivia. Se añadió una opción explícita
de hora normalizada al serializador y una regresión que conserva las 12:00 sin
desplazarlas. Demo conserva su conversión de instantes. Exportación real exige
administrador activo, Firebase, origen Firestore, Android y carga finalizada;
solo serializa pedidos ya leídos, sin consultas ni escrituras adicionales ni
datos personales. CSV operativo, no instantánea contable.

Correcciones de pruebas: dos CSV restauraban la plataforma simulada después
de las invariantes de Flutter; ahora usan TargetPlatformVariant. La prueba del
carrito elegía el primer Badge global (ahora campana); se acotó al destino
Carrito. Se conservan todas las aserciones y casos. Primer intento: 375
aprobadas, 3 fallidas. Dos imports redundantes detectados después se retiraron.
Estos reintentos no se suman al total final.

### Validación definitiva integrada

`scripts/Validate-Delivery.ps1 -Full`: salida 0. Incluye `flutter pub get`,
`flutter analyze` sin observaciones, suite Flutter completa y emuladores Auth/
Firestore con proyectos demo-*. Resultado final sin sumar reintentos:

| Fase | Aprobadas | Fallidas | Skipped del runner |
| --- | ---: | ---: | ---: |
| Flutter integrada (CSV, UI, empleados, pedidos, offline/FCM/PDF) | 378 | 0 | 0 |
| Unidades backend | 21 | 0 | 0 |
| Integración credenciales y HTTP Render local | 19 | 0 | 0 |
| Reglas empleados Spark y checkout | 87 | 0 | 0 |
| Reglas empleados Render | 29 | 0 | 0 |
| Pedidos múltiples, FEFO, cancelación y restitución | 39 | 0 | 0 |
| Reglas inventario, farmacias, historial y logística | 40 | 0 | 0 |
| Reglas inventario/farmacias Render | 14 | 0 | 0 |
| **Total final** | **627** | **0** | **0** |

**Un callable adicional excluido por filtro** porque requiere Functions, no
iniciado en este alcance HTTP Render. No se cuenta como skipped por Node.
`npm audit --omit=dev`: salida 0, **0 vulnerabilidades**. SDK local: Flutter
3.47.7/Dart 3.13.5 y Node 26.9.0; backend conserva Node 22 declarado.

Matriz de UI de cuatro roles: anchos 320/360/390/430 y escalas 1/1,6/2,
sin excepciones/overflow en los casos evaluados. Presentación sin banner técnico
ni DEBUG aprobada; estados pendientes/conflictos conservados y probados.
23 SVG XML válidos y 13 fotos PNG existentes; assets declarados por carpetas en
pubspec, sin dependencias eliminadas. Icono/splash conservan manifest y recursos
Android; la compilación/prueba iOS requiere macOS/Xcode.

### APK definitivo integrado

`scripts/Build-PharmaLab.ps1 -Demo`: salida 0, assembleRelease en 478,4 s.

- `build/app/outputs/flutter-apk/app-release.apk`, **83.911.951 bytes (80,0 MiB)**.
- Generado el 05/12/2026 a las 06:36:35, hora Bolivia.
- SHA-256: `551FC6782B8FC7026824026EA97A3882BCD827FB58B8C91B059478419C0A6D18`.
- Firma válida Android Debug existente, mismo certificado anterior; sin nuevas
  claves. Versión 1.0.0 (1), paquete com.example.proyecto_final_movil,
  minSdk 24, targetSdk 36. Release de demostración, no firma de distribución.
- Render `https://pharmlab-api.onrender.com` y proyecto `proyecto-pharmalab`
  verificados dentro de libapp.so en arm64-v8a, armeabi-v7a y x86_64; build
  declara PHARMALAB_DEPLOYMENT=render sin habilitar Spark.
- **41 assets declarados comprobados dentro del APK por SHA-256**, sin ausentes
  ni diferencias: incluye Salbutamol, fotografías, SVG y fuentes. Canal nativo
  CSV encontrado en DEX; recursos Android de icono y splash presentes.
- Advertencias futuras de Kotlin sin error de build; no se migraron versiones.

Datos/estabilidad e integración local preparados para entrega de demostración.
Pendientes: prueba física de ESTE APK, CSV/selector Android, FCM con app cerrada,
caducidad/conflictos físicos e iOS si se entrega esa plataforma. La suite no
certifica despliegue remoto actualizado ni todas las operaciones en producción.
GitHub: revisar y autorizar push posterior; Firebase/Render: comparar versiones
remotas y autorizar cualquier publicación necesaria, sin repetir despliegues de
funcionalidades ya confirmadas por el usuario. Ver pasos manuales al final.
El artefacto y los 532 casos del antecedente siguiente son históricos.

Logs actuales: `design-integration-validation-test-output.log` (primer intento),
`design-integration-final-test-output.log` (imports),
`design-integration-verified-test-output.log` (final),
`design-integration-audit-test-output.log` y
`design-integration-release-test-output.log` y
`design-integration-artifact-test-output.log`. Excluidos de Git.

## Antecedente: auditoría anterior a diseño

## Alcance definitivo

Auditoría de estabilidad y preparación local de entrega. No se amplía alcance,
no se modifica diseño y se conserva el trabajo integrado de los tres roles de
desarrollo. **Recuperación y cambio obligatorio de contraseñas de empleados:
pospuestos.** Los empleados nuevos utilizan directamente la contraseña asignada
por el administrador y `credencial_estado: normal`. La recuperación por correo
del cliente permanece independiente. Las restricciones de credenciales antiguas
se conservan; no se normalizan cuentas reales automáticamente.

## Inspección y cobertura

- Empleados: `EmployeeRepository` crea Auth mediante instancia secundaria y
  aprovisiona empleado, perfil y contador en transacción. Alta parcial se informa
  como pendiente, no como éxito. Edición/activación/desactivación mantienen
  `usuarios` y `empleado` coherentes; identificadores y vínculos se preservan.
- Inicio de sesión Firebase: perfiles activos, credencial normal y vínculo/cargo
  únicos para vendedor y repartidor. Administrador heredado conserva acceso.
  Backend comprueba actor y repartidor asignable, no solo la visibilidad de UI.
- Pedidos: cobertura de varios productos/lotes, FEFO y FIFO, vencimiento Bolivia,
  unidades comerciales/base, concurrencia, idempotencia, rollback, cancelación
  y restitución única. Entrega fallida conserva reserva; no descuenta de nuevo
  al aprobar/asignar/entregar.
- Farmacias: gestión, permisos por farmacia, deuda/regularización, auditoría y
  bloqueo de compra existentes. Catálogo e historial siguen accesibles con deuda.
- Regresión del trabajo integrado: suite Flutter completa, carrito/persistencia,
  perfil/cola offline, reconciliación, PDF, notificaciones y navegación de cuatro
  roles; backend incluye outbox FCM y aislamiento de dispositivos por cuenta.
  Tests locales no certifican recepción FCM real ni rendimiento físico.

## Corrección localizada durante esta auditoría

La primera ejecución de `Validate-Delivery.ps1 -Full` pasó analyze, 283 pruebas
Flutter y 195 pruebas Node, pero falló un caso callable con
`functions/internal` en lugar de `functions/unauthenticated`. El runner inicia
Auth y Firestore, no Functions. Su filtro negativo de inclusión también podía
coincidir con el nombre de archivo bajo Node 26 y ejecutar el caso excluido.
Se cambió a `--test-skip-pattern` explícito; no se alteró la lógica de pedidos ni
se debilitó ninguna regla. La prueba requiere Functions y queda fuera de este
alcance Render. El flujo HTTP real contra emuladores sí se ejecuta.

También se amplió la prueba existente de edición/desactivación de empleados
para comprobar reactivación coherente en ambos documentos, con variantes Spark
y Render. No se reimplementó gestión de empleados.

Archivos modificados en esta auditoría: `functions/scripts/validate-delivery.cjs`,
`functions/test/employees.rules.cjs`, `docs/colaboracion/PLAN_TRABAJO.md`,
`docs/colaboracion/PROGRESO.md` y los dos documentos de cierre/entrega.
Los cambios locales anteriores de Android, acceso de empleados y presentación
se conservaron. El arreglo Android de rutas D:/C: es antecedente de esta sesión,
no un nuevo cambio de arquitectura. No se modificaron reglas ni índices aquí.

## Evidencia vigente

`scripts/Validate-Delivery.ps1 -Full`: salida 0 en la repetición completa con
runner corregido. `flutter analyze`: sin observaciones.

| Fase de la ejecución final | Aprobadas | Fallidas | Omitidas reportadas |
| --- | ---: | ---: | ---: |
| Flutter completa | 283 | 0 | 0 |
| Unidades: acceso/credenciales/inventario/notificaciones | 21 | 0 | 0 |
| Integración Auth/credenciales y HTTP Render local | 19 | 0 | 0 |
| Reglas empleados Spark y checkout | 87 | 0 | 0 |
| Reglas empleados Render | 29 | 0 | 0 |
| Pedidos múltiples y regresión | 39 | 0 | 0 |
| Reglas inventario/farmacias/historial/logística | 40 | 0 | 0 |
| Reglas inventario/farmacias Render | 14 | 0 | 0 |
| **Total final** | **532** | **0** | **0** |

**Un caso adicional excluido por filtro**: callable autenticado, que requiere
Functions y no pertenece al flujo HTTP Render. Node no lo cuenta como `skipped`:
532 aprobadas, 0 fallidas y 1 excluida del universo previsto. No se suman los
reintentos previos al total. Las variantes de reglas son ejecuciones distintas
del mismo contrato, no 532 funcionalidades independientes. Primer intento:
478 aprobadas y 1 fallida; el fallo del runner se corrigió y la repetición pasó.

`npm.cmd --prefix functions audit --omit=dev`: salida 0, **0 vulnerabilidades**
(informativas, bajas, moderadas, altas y críticas: todas 0).

`scripts/Build-PharmaLab.ps1 -Demo`: salida 0, `assembleRelease` en 575,8 s.
APK generado y verificado:

- Ruta: `build/app/outputs/flutter-apk/app-release.apk`.
- Tamaño: 82.589.858 bytes (78,8 MiB).
- SHA-256: `E0BBBE910793ACD49BC1B585F3F3BD7E4CD84C47467D5B8611BFA6DE42BC1C3C`.
- `apksigner verify --print-certs`: salida 0, certificado `Android Debug`.
  Se reutilizó la clave debug existente; no se generaron claves privadas.
  Es un release de demostración, no una firma de distribución formal.
- Paquete `com.example.proyecto_final_movil`, versión `1.0.0` (1), minSdk 24,
  targetSdk 36; ABI arm64-v8a, armeabi-v7a y x86_64.
- Build con `PHARMALAB_DEPLOYMENT=render` y
  `PHARMALAB_API_URL=https://pharmlab-api.onrender.com`, sin habilitar Spark.
  La URL se verificó directamente dentro de `libapp.so` en las tres ABI del
  APK; no solo en el script. El build usa `lib/main.dart` y Firebase real.
- Advertencias de compatibilidad futura de Kotlin y APIs Java obsoletas no
  bloquearon la compilación; no se migraron dependencias durante el cierre.

**Datos y estabilidad: preparados localmente para entrega de demostración**, con
regresión automatizada aprobada y artefacto construido. Pendientes de aceptación:
prueba física final de este APK y correspondencia con backend/reglas remotos.
No se afirma que todos los flujos de los compañeros estén certificados en
producción; la suite integrada aprobó sin regresiones detectadas.

Logs locales regenerables, excluidos de Git:
`final-validation-test-output.log` (primer intento),
`final-validation-retry-test-output.log` (validación corregida),
`final-npm-audit-test-output.log` y `final-release-test-output.log`.

Entorno local: Flutter 3.47.7, Dart 3.13.5 y Node 26.9.0; backend declara Node 22
para Render. No se certifica una nueva ejecución con Node 22 ni el servidor
remoto por estas pruebas. No se actualizaron dependencias para la entrega.

## Antecedentes de producción y límites

El usuario ya confirmó en teléfono/Firebase real: correlativos de catálogo y
farmacias, lotes, edición/unidad oficial, historial e índice, gestión comercial,
deuda/regularización y parte de offline/PDF. Se conserva esta evidencia histórica;
no se atribuye a una prueba física nueva de este APK.

No se hicieron commit, push, despliegues Render/Firebase ni modificaciones de
datos reales. Reglas e índice locales se conservan para reproducibilidad.
El estado remoto debe compararse y cualquier publicación debe autorizarse.
La preparación local no sustituye la prueba física final ni una firma formal.

Pasos de Firebase, Render, GitHub, instalación y pruebas imprescindibles:
[PASOS_MANUALES_ENTREGA.txt](PASOS_MANUALES_ENTREGA.txt).
