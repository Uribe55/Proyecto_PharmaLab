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
| Análisis y suite Flutter | Última ejecución anterior a esta preparación | AUTO: analyze limpio; 224 pruebas aprobadas | Repetir al integrar cambios de código |
| Seguridad/backend de las dos correcciones | Emulador: 10 + 13 pruebas de la última validación | AUTO: 23 aprobadas | No extrapolar a todos los endpoints o escenarios reales |
| Pedidos múltiples, cancelación/restitución y logística | Código y pruebas en `functions/test/`, `test/`; evidencia histórica en docs | IMPLEMENTADO / cobertura automatizada existente | Integrante 1: validar extremos y teléfono; no reimplementar de entrada |
| Gestión completa de farmacias, cuenta y recuperación de empleados | Código parcial/existente; alcance final no certificado | PENDIENTE de auditoría y validación dirigida | Integrante 1 delimita brechas antes de editar |
| Persistencia de sesión y carrito entre reinicios | Auth existente, carrito actual en memoria | PENDIENTE de verificación/completar | Integrante 2, separar sesión Auth de restauración del perfil/carrito |
| Offline persistente general | Cola demo en memoria; SQLite solo para checkout pendiente | PENDIENTE | Integrante 2 define contrato sin duplicar compras |
| Notificaciones FCM | Avisos actuales locales/simulados | PENDIENTE | Integrante 2; validar segundo plano/app cerrada |
| PDF, rendimiento físico, reconexión y documentación técnica | No certificados por esta actualización | PENDIENTE | Integrante 2 |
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

Los fallos posteriores deben registrarse como regresión nueva con entorno y evidencia; no borrar el antecedente PROD ni atribuirle cobertura que no tuvo.
