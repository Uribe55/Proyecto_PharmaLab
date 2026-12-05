# Progreso vigente al 04/12/2026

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
| Publicación de reglas actualizadas | Usuario | PROD, publicación confirmada | No volver a publicar por este pendiente; hash remoto no aportado |
| Índice `pedidos: id_cliente ASC + fecha_pedido DESC` | Usuario, creado manualmente y consulta comprobada | PROD | Conservar definición local versionada |
| Análisis y suite Flutter | Última ejecución de la rama `feature/funcionalidades` | AUTO: analyze limpio; 276 pruebas Flutter aprobadas | Backend 67 y reglas 117 + 33 aprobadas; no extrapolar a producción |
| Seguridad/backend de las dos correcciones | Emulador: 10 + 13 pruebas de la última validación | AUTO: 23 aprobadas | No extrapolar a todos los endpoints o escenarios reales |
| Pedidos múltiples, cancelación/restitución y logística | Código y pruebas en `functions/test/`, `test/`; evidencia histórica en docs | IMPLEMENTADO / cobertura automatizada existente | Integrante 1: validar extremos y teléfono; no reimplementar de entrada |
| Gestión completa de farmacias, cuenta y recuperación de empleados | Código parcial/existente; alcance final no certificado | PENDIENTE de auditoría y validación dirigida | Integrante 1 delimita brechas antes de editar |
| Persistencia de sesión y carrito entre reinicios | Integrante 2: restauración de perfil, carrito y perfil offline del repartidor | IMPLEMENTADO / AUTO: carrito + perfil offline 72 h; analyze limpio | Prueba física de cierre y cambio de cuenta; no mezclar farmacias |
| Offline persistente general | Integrante 2: cola SQLite del repartidor con reconciliación y conflictos persistentes | IMPLEMENTADO / AUTO: cola, conflicto, reconexión y UI; PROD físico: registro offline y sincronización | Validar en teléfono un conflicto con entrega ya cerrada; no duplica checkout |
| Notificaciones FCM | Integrante 2: cliente FID por cuenta, historial por UID, emisor backend con outbox y reintentos | IMPLEMENTADO / AUTO: 7 de store, 5 de servicio, 4 del emisor, 3 de integración y reglas; PROD parcial: permisos y canal Android habilitados | PENDIENTE entrega FCM real con app cerrada y redespliegue Render |
| PDF, rendimiento físico, reconexión y documentación técnica | Integrante 2: PDF con logo/Noto Sans, pruebas de reconexión y docs | PDF AUTO + PROD físico (logo, importes e histórico); reconexión AUTO; rendimiento PENDIENTE físico; documentación IMPLEMENTADO | Medir rendimiento en dispositivo autorizado; no certificar PROD sin esa evidencia |
| UI de cuatro roles, recursos, icono/splash, CSV | Pantallas/componentes existentes; mejoras no realizadas aquí | PENDIENTE | Integrante 3; pruebas físicas con alcance explícito |
| APK release firmado | No acreditado en esta actualización | PENDIENTE | Integrante 1; custodiar firma fuera de Git |
| Versión base colaborativa | Main local con correcciones previas sin commit | BASE POR FIJAR | Revisar y registrar código + documentación antes de ramificar |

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
| 04/12/2026: sesión, carrito, offline, FCM cliente y PDF | Integrante 2 | feature/funcionalidades | IMPLEMENTADO / AUTO local; sin prueba física ni PROD | `lib/screens/bootstrap_screen.dart`, `role_home.dart`, `lib/data/datasources/{cart_store,offline_action_store}.dart`, `lib/services/{cart_service,sync_service,connectivity_monitor,push_service,receipt_service}.dart`, pantallas/widgets relacionados, `pubspec.yaml`, Android, `test/` y docs | `flutter analyze` limpio; 234 pruebas Flutter aprobadas; `flutter build apk --debug` compilado | Emisor FCM y validación física pendientes; sin commit, push ni despliegue | Revisar cambios y autorizar commit; luego prueba en dispositivo |
| 04/12/2026: cierre de fases 1–5 | Integrante 2 | feature/funcionalidades | IMPLEMENTADO / AUTO local; FCM real y offline físico PENDIENTES | Perfil de sesión 72 h, caché de entregas, conflictos persistentes, PDF con logo/Noto Sans, modos de ejecución, registro FID, historial por UID, emisor con outbox, reglas `dispositivos_fcm`, docs | `flutter analyze` limpio; 275 Flutter; 65 backend; 117 reglas Spark/logística; 33 reglas Render; APK debug con URL Render | Sin publicar reglas, sin redesplegar Render, sin commit/push | Autorizar publicación/redespliegue y prueba física FCM |
| 04/12/2026: revisión técnica final | Integrante 2 | feature/funcionalidades | IMPLEMENTADO / AUTO local; FCM real y privacidad en app cerrada PENDIENTES | Recuperación de outbox varado, aviso atómico en transacción, dedup por ocurrencia, data-only con verificación de UID, logout que desvincula FCM, reclamación de dispositivo inactivo, revalidación de sesión antes de escrituras remotas | `flutter analyze` limpio; 275 Flutter; 65 backend (Node 22); 117 reglas Spark/logística; 33 Render; `npm audit` 0 vulnerabilidades | Sin dispositivo físico ni emisor desplegado; sin commit, push, publicación ni despliegue | Revisar informe, autorizar commit y despliegue seguro |
| 04/12/2026: validación física y cierre local | Integrante 2 | feature/funcionalidades | PROD físico parcial + AUTO; commit local | Sesión del repartidor sin Internet tras detención forzada, entregas locales, operaciones offline, estado pendiente, sincronización, actualización desde cliente, pedidos múltiples por Render, PDF con logo e importes, canal Android. Caso `PED010`: 2 productos, 25 unidades, `Bs 4.100,00`, entregado | `flutter analyze` limpio; 276 Flutter; 67 backend (Node 22); 117 reglas Spark; 33 Render; APK debug | FCM real con app cerrada, caducidad de sesión, conflictos no ejercitados y reglas publicadas siguen PENDIENTES | Commit local sin push; publicar reglas y redesplegar Render con autorización |

Los fallos posteriores deben registrarse como regresión nueva con entorno y evidencia; no borrar el antecedente PROD ni atribuirle cobertura que no tuvo.
