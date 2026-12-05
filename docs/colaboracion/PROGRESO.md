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
| Publicación de reglas de la base previa al Bloque 2 | Usuario | PROD, publicación confirmada | El usuario confirmó también la publicación y pruebas del Bloque 2; conservar ambas correcciones |
| Índice `pedidos: id_cliente ASC + fecha_pedido DESC` | Usuario, creado manualmente y consulta comprobada | PROD | Conservar definición local versionada |
| Análisis y suite Flutter | Última ejecución anterior a esta preparación | AUTO: analyze limpio; 224 pruebas aprobadas | Repetir al integrar cambios de código |
| Seguridad/backend de las dos correcciones | Emulador: 10 + 13 pruebas de la última validación | AUTO: 23 aprobadas | No extrapolar a todos los endpoints o escenarios reales |
| Pedidos múltiples, cancelación/restitución y logística | Código y pruebas en `functions/test/`, `test/`; evidencia histórica en docs | IMPLEMENTADO / cobertura automatizada existente | Integrante 1: validar extremos y teléfono; no reimplementar de entrada |
| Gestión administrativa de farmacias y cuenta — Bloque 2 | Integrante 1: formulario existente, repositorio Firestore y auditoría atómica | PROD según usuario: gestión, deuda, bloqueo, regularización, activación/desactivación y eventos visibles | Conservar; UID actor y puntero no visibles en la captura aportada |
| Recuperación de empleados | Integrante 1: propuesta de código Bloque 3 | CANDIDATO / AUTO parcial: 6 pruebas Node con dobles | Ejecutar Flutter y emuladores antes de desplegar |
| Persistencia de sesión y carrito entre reinicios | Auth existente, carrito actual en memoria | PENDIENTE de verificación/completar | Integrante 2, separar sesión Auth de restauración del perfil/carrito |
| Offline persistente general | Cola demo en memoria; SQLite solo para checkout pendiente | PENDIENTE | Integrante 2 define contrato sin duplicar compras |
| Notificaciones FCM | Avisos actuales locales/simulados | PENDIENTE | Integrante 2; validar segundo plano/app cerrada |
| PDF, rendimiento físico, reconexión y documentación técnica | No certificados por esta actualización | PENDIENTE | Integrante 2 |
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

Los fallos posteriores deben registrarse como regresión nueva con entorno y evidencia; no borrar el antecedente PROD ni atribuirle cobertura que no tuvo.

## Bloque 3 — candidato para revisión local

Paquete preparado a partir del ZIP de la rama de estabilidad. 6 pruebas unitarias Node con dobles aprobadas; sintaxis Node comprobada. No se ejecutó Flutter, compilación de reglas ni integración con Auth/Firestore por falta de entorno instalado. No se publicaron reglas ni se desplegó Render. Ver `../BLOQUE_3_EMPLEADOS_GUIA.txt`.
