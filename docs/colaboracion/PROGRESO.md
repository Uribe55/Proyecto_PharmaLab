# Progreso vigente al 04/12/2026

## Corrección FCM posterior al cierre — 05/12/2026

Reporte de dos teléfonos con sesiones abiertas y captura de outbox con
`detalle: sin_dispositivos`. El emisor no encontraba instalación activa del
destinatario; no era confirmación de entrega. Causa de configuración encontrada:
manifest Android sin opt-in obligatorio de FID aunque el cliente usa register/
onRegistered. Añadido firebase_messaging_installation_id_enabled=true. Brecha
independiente: pedido nuevo notificaba solo al cliente, no al vendedor.

Corrección local: registro FCM con reintento al resumir, inicialización concurrente
compartida, timeout y limpieza de listeners; errores sin secretos. Sin dispositivos
deja el aviso pendiente con reintento acotado, no enviado. Outbox transaccional
extendido con distribución durable/idempotente a vendedores activos y vinculados;
aprobación al cliente conservada. Reglas, índices, arquitectura de inventario y
UI sin cambios. Datos históricos reales intactos; sin commit/push/despliegues.
Validación definitiva: analyze limpio; 379 Flutter + 251 backend/reglas = 630
aprobadas, 0 fallidas y 0 omitidas del runner; 1 callable excluido por requerir
Functions fuera del alcance HTTP Render. npm audit --omit=dev: 0 vulnerabilidades.
APK corregido generado (436 s), 83.911.987 bytes, firma debug existente válida.
Manifest compilado FID=true; Render y Firebase correctos en tres ABI.
SHA-256: 11E8E794495FE89CBA4DCA7CA1EB625693A56FEE03051D4BCFE459812FF18B3D.
Ruta: build/app/outputs/flutter-apk/app-release.apk. Prueba física pendiente. La evidencia de 627 casos y APK de abajo es
anterior a esta corrección. Guía: ../FCM_CORRECCION_Y_PRUEBA.txt.

## Integración final de diseño — estado vigente 05/12/2026

Esta sección sustituye el alcance del cierre anterior. Usuario autoriza integrar
diseño y realizar respaldos/commits locales; siguen prohibidos push, despliegues
y modificaciones de Firebase real. `origin/feature/diseno-ui` disponible y
verificada en `b8c6901` (83 archivos). Estabilidad `0425ab7` y funcionalidades
`ba67786` ya son ancestros de main; no se repiten fusiones. Estado previo
`23d783f`; correcciones locales preservadas en `87b74cd` y respaldo completo en
`.firebase/integration-backup-20261205/` (patch, ZIP y bundles).

Conflictos combinados: `app_header.dart` conserva diseño/avatares y campana FCM;
`delivery_card.dart` conserva tarjetas/modal accesibles y estados pendientes,
reintentos/conflictos offline. CSV remoto corrige doble conversión de fechas ya
normalizadas a Bolivia y exige administrador activo. No cambia consultas,
servicios de datos, backend, reglas, índices, dependencias ni firma. Empleados
con contraseña asignada y credencial normal; recuperación y cambio obligatorio
siguen POSPUESTOS. Banner técnico no conectado; DEBUG desactivado.

Primer intento integrado: analyze limpio; 375 Flutter aprobadas y 3 fallidas
por entorno de plataforma de dos pruebas CSV y selector ambiguo de Badge del
carrito tras conservar FCM. Se corrigieron sin eliminar pruebas ni aserciones.
Siguiente analyze detectó dos imports redundantes en esas pruebas, retirados.
Validación definitiva `Validate-Delivery.ps1 -Full`: salida 0, analyze limpio;
**378 Flutter + 249 backend/reglas = 627 aprobadas, 0 fallidas**. Skipped del
runner: 0; **1 callable excluido** por necesitar Functions fuera del alcance
HTTP Render. Reintentos no sumados. CSV, presentación cuatro roles, matriz
320–430 px/texto hasta 2×, empleados, FEFO, cancelaciones, offline, FCM y PDF
incluidos. `npm audit --omit=dev`: 0 vulnerabilidades. 23 SVG XML válidos y 13
fotos PNG comprobadas. Nuevo APK integrado generado con salida 0 en 478,4 s:
`build/app/outputs/flutter-apk/app-release.apk`, 83.911.951 bytes, firma debug
existente válida, sin nuevas claves. SHA-256:
`551FC6782B8FC7026824026EA97A3882BCD827FB58B8C91B059478419C0A6D18`.
41 assets del APK comparados por hash sin diferencias; URL Render y proyecto
Firebase presentes en las tres ABI; icono/splash y canal nativo CSV incluidos.
Pendiente prueba física de este APK y correspondencia remota; sin push ni
despliegues. Los 532 casos y APK descritos debajo son antecedentes previos a
diseño. Detalle y límites en
`../CIERRE_FINAL_PHARMALAB.md`.

## Estado vigente de entrega — 05/12/2026

Esta sección y `../CIERRE_FINAL_PHARMALAB.md` prevalecen sobre los antecedentes
históricos que siguen. Alcance definitivo autorizado: auditoría de estabilidad,
validación completa, APK release de demostración y documentación; sin nuevas
funciones, cambios estéticos, commit, push, despliegues ni datos reales.

**Recuperación y cambio obligatorio de contraseñas de empleados: POSPUESTOS.**
Los empleados nuevos usan directamente la contraseña asignada por el
administrador con `credencial_estado: normal`. Las menciones posteriores al
Bloque 3, recuperación o credenciales temporales describen trabajo histórico,
no funcionalidades comprometidas para esta entrega. Se conservan restricciones
de cuentas antiguas y recuperación independiente de clientes.

Auditoría: gestión existente de empleados, edición y activación/desactivación
transaccional inspeccionadas. Prueba ampliada para reactivación coherente en
`empleado` y `usuarios`. Corregido el runner Node: usar exclusión explícita
`--test-skip-pattern` para el callable que requiere Functions; el patrón negativo
anterior podía incluirlo al coincidir con el archivo bajo Node 26. Primer intento:
283 Flutter y 195 Node aprobadas, 1 fallo de infraestructura callable. No se
modificó lógica comercial ni se debilitaron reglas. Repetición completa de
`Validate-Delivery.ps1 -Full`: salida 0, analyze limpio, **283 Flutter + 249
backend/reglas = 532 aprobadas, 0 fallidas**. Node reporta 0 skipped; **1 callable
excluido por filtro**, porque necesita Functions y el alcance es HTTP Render.
No sumar reintentos ni tratar variantes de reglas como funciones nuevas.
`npm audit --omit=dev`: 0 vulnerabilidades. Pruebas en emuladores demo-*;
Node local 26.9.0, Node 22 sigue declarado para producción.

APK release demo generado con `scripts/Build-PharmaLab.ps1 -Demo`, salida 0:
`build/app/outputs/flutter-apk/app-release.apk`, 82.589.858 bytes, firma debug
existente verificada por apksigner; sin nuevas claves privadas. URL
`https://pharmlab-api.onrender.com` comprobada dentro de libapp.so en las tres
ABI; build declara deployment Render. SHA-256 y detalle de suites en el cierre.
Datos/estabilidad listos localmente para demostración; aceptación física de este
APK y correspondencia con versión remota pendientes. No se hicieron nuevos
cambios visuales ni modificaciones funcionales ajenas al cierre.

La evidencia PROD anterior sigue siendo la reportada por el usuario; AUTO no
certifica el APK en teléfono ni la versión remota de Render. Conservar índice
local y reglas publicadas ya verificadas. Guía: `../PASOS_MANUALES_ENTREGA.txt`.

## Android: rutas entre unidades — 05/12/2026

Reproducido el fallo de creación de `:firebase_messaging:compileDebugUnitTestSources`: AGP intentaba relativizar `build/firebase_messaging` en D: respecto del plugin de Pub Cache en C:. Corrección localizada en `android/build.gradle.kts`: solo los subproyectos situados en otra unidad conservan outputs en su propio directorio `build`; la aplicación mantiene su salida Flutter habitual. No se modifican dependencias, firma, configuración Firebase/Render ni cambios locales previos. Comprobación de creación de tareas con `--dry-run`: BUILD SUCCESSFUL. Compilación `flutter build apk --debug --dart-define=PHARMALAB_DEPLOYMENT=render --dart-define=PHARMALAB_API_URL=https://pharmlab-api.onrender.com`: correcta; APK generado en `build/app/outputs/flutter-apk/app-debug.apk`. No equivale a release firmado ni a prueba física. Si el IDE conserva el diagnóstico anterior, recargar proyectos Java o limpiar su workspace de lenguaje y reiniciar VS Code. Sin commit, push ni despliegues.

## Corrección visual de entrega — 05/12/2026

Por solicitud expresa del usuario, cambio localizado en `main`: retirada la franja técnica global que mostraba `FirebaseEnvironment.modeLabel` desde el builder de `PharmaLabApp` (`lib/main.dart`). `debugShowCheckedModeBanner: false` ya estaba configurado y se conserva. Sin cambios en validaciones Firebase/Render, bloqueo de configuración inválida, avisos de sesión offline, sincronización pendiente, deuda o errores operativos. Se preservan los cambios locales del paquete de estabilidad.

AUTO: `flutter analyze` sin observaciones y 42 pruebas relacionadas aprobadas. Cuatro nuevas pruebas de presentación recorren administrador, vendedor, repartidor y cliente, comprueban ausencia de franja/DEBUG y que el navegador utiliza toda la altura sin espacio superior reservado. Regresiones de configuración, sesión offline, cola, estados pendientes y flujos demo de los cuatro roles aprobadas. La prueba del repartidor se adaptó para desplazar la tarjeta hasta que sea pulsable tras el cambio de altura; conserva sus verificaciones funcionales. Validación visual física y APK release pendientes; sin commit, push ni despliegues en esta corrección.

## Integración de ramas — 05/12/2026

Fusión solicitada de `origin/feature/funcionalidades` (`ba67786`) en `main` (`c311f5b`), con prioridad a funcionalidades y conservación de estabilidad. Respaldo local: `respaldo/main-antes-fusion-20261205`. Se combinaron sesión/offline/FCM/PDF con auditoría comercial, deuda y recuperación de credenciales; los hooks de notificación conservan también el token de autorización. Una credencial temporal no restaura un módulo protegido ni habilita sincronización.

Validación local de la combinación: `flutter analyze` sin observaciones; 279 pruebas Flutter aprobadas. Ejecución de backend/credenciales/reglas: 106 aprobadas inicialmente y una prueba de arranque fallida por ausencia de `npm_execpath` al invocar Node directamente; corregido el entorno de ejecución, esa prueba pasó (107 casos ejecutados aprobados entre ambas ejecuciones). Ocho comprobaciones adicionales de reglas comerciales Render e historial aprobadas. Se excluyó la prueba callable porque solo se iniciaron Auth y Firestore, no Functions. Entorno de Node local: 26.9.0; el proyecto mantiene Node 22 como versión declarada de despliegue. No se certifican pruebas físicas, APK release ni comportamiento remoto por esta integración. Sin publicación de reglas, índices ni despliegue manual de Render; el push a GitHub fue autorizado expresamente por el usuario.

## Evidencia y estados

**PROD**: comprobado por el usuario en teléfono físico con Firebase real. **AUTO**: pruebas automatizadas locales/emuladores aprobadas; no equivale a producción. **IMPLEMENTADO**: código inspeccionado sin validación física acreditada para todo el flujo. **PENDIENTE**: desarrollar o validar el alcance indicado. **BASE POR FIJAR**: preparación local lista, falta commit común revisado.

Las comprobaciones PROD siguientes proceden del reporte del usuario del 04/12/2026; no se hicieron nuevas escrituras ni despliegues durante la preparación documental.

| Tarea | Responsable/evidencia | Estado | Próximo paso |
| --- | --- | --- | --- |
| Registro de productos con identificadores correlativos | Usuario, teléfono + Firebase real | PROD | Conservar; regresión solo si cambia una dependencia |
| Registro de categorías con identificadores correlativos | Usuario, teléfono + Firebase real | PROD | Conservar |
| Registro de nuevos lotes | Usuario, teléfono + Firebase real | PROD | Conservar |
| Edición de productos existentes | Usuario, teléfono + Firebase real | PROD | Conservar |
| Limpieza de `unidadMedida`, conservando `unidad_medida` | Usuario, teléfono + Firebase real | PROD | Mantener lectura heredada y escritura oficial |
| Historial del cliente sin error de consulta | Usuario, teléfono + Firebase real | PROD | Mantener filtro por farmacia y caché |
| Publicación de reglas de la base previa al Bloque 2 | Usuario | PROD, publicación confirmada | El usuario confirmó también la publicación y pruebas del Bloque 2; conservar ambas correcciones |
| Índice `pedidos: id_cliente ASC + fecha_pedido DESC` | Usuario, creado manualmente y consulta comprobada | PROD | Conservar definición local versionada |
| Análisis y suite Flutter | Última ejecución de la rama `feature/funcionalidades` | AUTO: analyze limpio; 276 pruebas Flutter aprobadas | Backend 67 y reglas 117 + 33 aprobadas; no extrapolar a producción |
| Seguridad/backend de las dos correcciones | Emulador: 10 + 13 pruebas de la última validación | AUTO: 23 aprobadas | No extrapolar a todos los endpoints o escenarios reales |
| Pedidos múltiples, cancelación/restitución y logística | Código y pruebas en `functions/test/`, `test/`; evidencia histórica en docs | IMPLEMENTADO / cobertura automatizada existente | Integrante 1: validar extremos y teléfono; no reimplementar de entrada |
| Gestión administrativa de farmacias y cuenta — Bloque 2 | Integrante 1: formulario existente, repositorio Firestore y auditoría atómica | PROD según usuario: gestión, deuda, bloqueo, regularización, activación/desactivación y eventos visibles | Conservar; UID actor y puntero no visibles en la captura aportada |
| Recuperación de empleados | Integrante 1: propuesta de código Bloque 3 | CANDIDATO / AUTO parcial: 6 pruebas Node con dobles | Ejecutar Flutter y emuladores antes de desplegar |
| Persistencia de sesión y carrito entre reinicios | Auth existente, carrito actual en memoria | PENDIENTE de verificación/completar | Integrante 2, separar sesión Auth de restauración del perfil/carrito |
| PDF, rendimiento físico, reconexión y documentación técnica | No certificados por esta actualización | PENDIENTE | Integrante 2 |
| Gestión completa de farmacias, cuenta y recuperación de empleados | Código parcial/existente; alcance final no certificado | PENDIENTE de auditoría y validación dirigida | Integrante 1 delimita brechas antes de editar |
| Persistencia de sesión y carrito entre reinicios | Integrante 2: restauración de perfil, carrito y perfil offline del repartidor | IMPLEMENTADO / AUTO: carrito + perfil offline 72 h; analyze limpio | Prueba física de cierre y cambio de cuenta; no mezclar farmacias |
| Offline persistente general | Integrante 2: cola SQLite del repartidor con reconciliación y conflictos persistentes | IMPLEMENTADO / AUTO: cola, conflicto, reconexión y UI; PROD físico: registro offline y sincronización | Validar en teléfono un conflicto con entrega ya cerrada; no duplica checkout |
| Notificaciones FCM | Integrante 2: cliente FID por cuenta, historial por UID, emisor backend con outbox y reintentos | IMPLEMENTADO / AUTO: 7 de store, 5 de servicio, 4 del emisor, 3 de integración y reglas; PROD parcial: permisos y canal Android habilitados | PENDIENTE entrega FCM real con app cerrada y redespliegue Render |
| PDF, rendimiento físico, reconexión y documentación técnica | Integrante 2: PDF con logo/Noto Sans, pruebas de reconexión y docs | PDF AUTO + PROD físico (logo, importes e histórico); reconexión AUTO; rendimiento PENDIENTE físico; documentación IMPLEMENTADO | Medir rendimiento en dispositivo autorizado; no certificar PROD sin esa evidencia |
| UI de cuatro roles, recursos, icono/splash, CSV | Pantallas/componentes existentes; mejoras no realizadas aquí | PENDIENTE | Integrante 3; pruebas físicas con alcance explícito |
| APK release firmado | No acreditado en esta actualización | PENDIENTE | Integrante 1; custodiar firma fuera de Git |
| Base utilizada para el Bloque 2 | `92e8306` en main al comenzar, árbol limpio | Rama local `feature/estabilidad` creada desde esa base | Sin push/merge; publicación remota de la base no auditada aquí |

## Bloque 2 de estabilidad: farmacias y estado de cuenta

Implementado el 04/12/2026 en `feature/estabilidad`, sin datos reales ni despliegues. Se preservan los estados PROD anteriores.

- Existentes y conservados: registro correlativo de farmacia, reserva/validación NIT, gestión de usuarios, bloqueo por deuda en `functions/src/orders.js`, catálogo e historial del cliente.
- Brechas encontradas: lista remota sin perfil vinculado; edición cliente rechazada por asumir cuenta interna sin farmacia; actualización administrativa solo en `usuarios`; cambio activo sin sincronizar farmacia; ausencia de administración real de deuda y de auditoría; simulador visible en perfil real; bandera de deuda no incorporada al login cliente.
- Correcciones: formulario actual ampliado con datos comerciales y pedidos por farmacia; guardado real transaccional de contacto/estado/deuda en ambos documentos; NIT/correo/vínculo preservados; motivo obligatorio, timestamp del servidor y administrador en evento inmutable; simulación separada; perfil Firebase de solo lectura; observación de banderas comerciales auditadas durante la sesión, cancelada al salir.
- Campos nuevos mínimos: `usuarios.ultimo_cambio_comercial` apunta a `{farmacia_id, evento_id}` para validar el par desde reglas; subcolección `farmacia_cliente/{id}/historial_comercial` para auditoría. No se crea otro campo de deuda ni se cambian registros existentes de forma masiva.
- Reglas locales en ambas variantes impiden escrituras parciales o estados incoherentes y reservan el estado comercial al administrador activo. La publicación de estas reglas requiere autorización separada; la publicación de las reglas base reportada por el usuario no incluye automáticamente este cambio nuevo.
- Pruebas Flutter: suite completa con 227 aprobadas (224 previas + 3 nuevas); comprobación dirigida final con 15 aprobadas y `flutter analyze` sin observaciones. La ruta Dart usa Firestore real; la validación automatizada del contrato de escritura se realiza en el emulador. No se afirma una prueba física nueva ni una ejecución Dart contra producción.
- Seguridad: nueva suite comercial 6 aprobadas con reglas Spark; ejecución de variante comercial Render junto con inventario/historial/empleados: 41 aprobadas; regresión Spark checkout: 58 aprobadas. Son ejecuciones con alcances/versiones diferentes, no 105 escenarios independientes nuevos.
- Backend de deuda: 2 pruebas dirigidas aprobadas con Firestore emulado, incluida regularización y conservación de stock/contador ante rechazo. `orders.js` permanece intacto. No se ejecutó la suite completa de callables/Render ni se consultó el servicio real.
- Guía y comandos: `../BLOQUE_2_FARMACIAS_GUIA.txt`. Índice de pedidos conservado, sin nuevos índices, dependencias, cambios offline/FCM/CSV/PDF ni modificación del tema.

## Registro de preparación

- Rama observada: `main`; HEAD inicial `06d4b8d` (no incluye aún las correcciones locales de la sesión anterior).
- Esta tarea agrega documentación y organización; no cambia lógica, índices, reglas ni datos. Los cambios de código visibles en `git status` ya estaban presentes antes de esta tarea.
- Verificaciones documentales: rutas/enlaces locales, definición del índice y configuraciones, alcance de cambios y conservación de archivos preexistentes. No se repitieron 224 pruebas por cambios exclusivamente documentales.
- El estado nuevo sustituye los pendientes de publicación del informe anterior `../CORRECCIONES_PRODUCTOS_PEDIDOS_VERIFICACION.txt`. No se alteró la evidencia histórica original.
- No hubo commit, tag, push, merge, ramas remotas ni despliegue en esta preparación. El protocolo permite al equipo fijar un SHA común revisado; no afirmar que HEAD actual ya lo representa.

## Registro por integrante

Agregar una fila por tarea propia; no sustituir registros ajenos. Incluir fecha y resultado concreto, no solo «probado».

| Fecha / tarea | Responsable | Rama | Estado y nivel de evidencia | Archivos modificados | Pruebas y entorno | Dependencias / problemas | Próximo paso |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 04/12/2026: preparación colaborativa | Preparación documental | main local | BASE POR FIJAR | AGENTS.md y docs/colaboracion/ | Revisión documental; sin nuevas pruebas de app | Commit de correcciones previas y acuerdo de SHA | Seguir PROTOCOLO_GIT.md |
| 04/12/2026: Bloque 2, administración de farmacias/cuenta | Integrante 1 | feature/estabilidad, base 92e8306 | IMPLEMENTADO / AUTO, no PROD | Servicio Pharma, formulario/lista de usuarios, widget historial, modelo/repositorio administrativo, perfil comercial cliente, dos variantes de reglas y pruebas; detalle en guía | Flutter 227; seguridad 6 + 41 + 58; backend dirigido 2; emulador localhost | Nuevas reglas sin publicar; pendiente teléfono; no se tocó Render | Revisar cambios y autorizar reglas/prueba física por separado |
| 04/12/2026: sesión, carrito, offline, FCM cliente y PDF | Integrante 2 | feature/funcionalidades | IMPLEMENTADO / AUTO local; sin prueba física ni PROD | `lib/screens/bootstrap_screen.dart`, `role_home.dart`, `lib/data/datasources/{cart_store,offline_action_store}.dart`, `lib/services/{cart_service,sync_service,connectivity_monitor,push_service,receipt_service}.dart`, pantallas/widgets relacionados, `pubspec.yaml`, Android, `test/` y docs | `flutter analyze` limpio; 234 pruebas Flutter aprobadas; `flutter build apk --debug` compilado | Emisor FCM y validación física pendientes; sin commit, push ni despliegue | Revisar cambios y autorizar commit; luego prueba en dispositivo |
| 04/12/2026: cierre de fases 1–5 | Integrante 2 | feature/funcionalidades | IMPLEMENTADO / AUTO local; FCM real y offline físico PENDIENTES | Perfil de sesión 72 h, caché de entregas, conflictos persistentes, PDF con logo/Noto Sans, modos de ejecución, registro FID, historial por UID, emisor con outbox, reglas `dispositivos_fcm`, docs | `flutter analyze` limpio; 275 Flutter; 65 backend; 117 reglas Spark/logística; 33 reglas Render; APK debug con URL Render | Sin publicar reglas, sin redesplegar Render, sin commit/push | Autorizar publicación/redespliegue y prueba física FCM |
| 04/12/2026: revisión técnica final | Integrante 2 | feature/funcionalidades | IMPLEMENTADO / AUTO local; FCM real y privacidad en app cerrada PENDIENTES | Recuperación de outbox varado, aviso atómico en transacción, dedup por ocurrencia, data-only con verificación de UID, logout que desvincula FCM, reclamación de dispositivo inactivo, revalidación de sesión antes de escrituras remotas | `flutter analyze` limpio; 275 Flutter; 65 backend (Node 22); 117 reglas Spark/logística; 33 Render; `npm audit` 0 vulnerabilidades | Sin dispositivo físico ni emisor desplegado; sin commit, push, publicación ni despliegue | Revisar informe, autorizar commit y despliegue seguro |
| 04/12/2026: validación física y cierre local | Integrante 2 | feature/funcionalidades | PROD físico parcial + AUTO; commit local | Sesión del repartidor sin Internet tras detención forzada, entregas locales, operaciones offline, estado pendiente, sincronización, actualización desde cliente, pedidos múltiples por Render, PDF con logo e importes, canal Android. Caso `PED010`: 2 productos, 25 unidades, `Bs 4.100,00`, entregado | `flutter analyze` limpio; 276 Flutter; 67 backend (Node 22); 117 reglas Spark; 33 Render; APK debug | FCM real con app cerrada, caducidad de sesión, conflictos no ejercitados y reglas publicadas siguen PENDIENTES | Commit local sin push; publicar reglas y redesplegar Render con autorización |

Los fallos posteriores deben registrarse como regresión nueva con entorno y evidencia; no borrar el antecedente PROD ni atribuirle cobertura que no tuvo.

## Bloque 3 — candidato para revisión local

Paquete preparado a partir del ZIP de la rama de estabilidad. 6 pruebas unitarias Node con dobles aprobadas; sintaxis Node comprobada. No se ejecutó Flutter, compilación de reglas ni integración con Auth/Firestore por falta de entorno instalado. No se publicaron reglas ni se desplegó Render. Ver `../BLOQUE_3_EMPLEADOS_GUIA.txt`.


## 05/12/2026 — cierre de estabilidad para entrega (alcance reducido)

Decisión del responsable: se posponen recuperación administrativa y cambio obligatorio de contraseña de empleados. El ZIP local ya conserva la contraseña asignada por el administrador y las altas con credencial normal; se mantienen los bloqueos históricos. Este candidato refuerza vínculo/cargo de vendedores y repartidores y evita asignar entregas nuevas a repartidores restringidos o duplicados; añade una prueba HTTP, un validador reproducible y preparación del APK con firma local. No se cambian reglas de negocio de inventario, farmacias, pedidos o trabajo de otros integrantes. Node 22: 10 pruebas unitarias (4 nuevas + 6 históricas) aprobadas. Flutter, emuladores, despliegue y APK no ejecutados en este entorno; quedan pendientes de validación local/física. Ver [CIERRE_ESTABILIDAD_ENTREGA.md](../CIERRE_ESTABILIDAD_ENTREGA.md). Los registros anteriores son evidencia histórica y no certifican este candidato.
