# Plan colaborativo

## Corrección FCM autorizada — 05/12/2026

Estabilidad revisa el envío existente de funcionalidades por reporte del usuario.
Brecha comprobada: pedido nuevo solo notifica al cliente. Extender el outbox
transaccional con distribución durable a vendedores activos/vinculados, sin
alterar inventario, FEFO, Auth, reglas ni pantallas. Mantener aislamiento por UID,
FID y mensajes data-only. Verificar aprobación al cliente con transporte simulado
y registrar límites del diagnóstico remoto. Pruebas en demo/emuladores; sin push,
despliegues, claves nuevas ni modificaciones de Firebase real.

## Integración final de diseño autorizada — 05/12/2026

Integrador/estabilidad: incorporar `origin/feature/diseno-ui` (`b8c6901`) sobre
main preservado. Usuario autoriza respaldo y commits locales necesarios, sin
push ni despliegues. Prioridad visual al diseño; datos, seguridad, empleados,
offline, FCM y PDF conservan el contrato vigente. Resolución combinada de
encabezados (avatar/diseño + campana FCM) y entregas (diseño + estado pendiente y
conflicto). CSV administrativo reutiliza pedidos ya autorizados del dashboard,
sin consultas/escrituras adicionales; respeta fechas ya normalizadas a Bolivia
y se limita al administrador activo. No reintroducir banner técnico ni
recuperación/cambio obligatorio de empleados. Validar integración completa y
reconstruir APK antes de certificar la entrega.

## Cierre autorizado de estabilidad — 05/12/2026

Integrante 1: auditoría final solicitada por el usuario, sin ampliar funciones ni
modificar diseño. Superficies: scripts de validación/build, pruebas de empleados
y documentos de cierre. Contrato de entrega: empleados nuevos usan contraseña
asignada y credencial normal; recuperación y cambio obligatorio de empleados
quedan pospuestos. No reimplementar farmacias, FEFO, correlativos ni trabajo de
compañeros. Conservar reglas e índices locales; no publicar ni escribir datos
reales. APK `-Demo` reutiliza firma local existente y conecta Firebase/Render.
La sección vigente de PROGRESO y CIERRE_FINAL_PHARMALAB documentan la evidencia;
las tareas antiguas de recuperación descritas debajo son antecedentes.

Objetivo: tres ramas desde el mismo SHA revisado de `main`. No iniciar implementaciones hasta fijar la base según [protocolo](PROTOCOLO_GIT.md). La preparación documental no crea ni publica ramas.

## Distribución actualizada

| Integrante / rama | Trabajo pendiente | Exclusiones y aceptación |
| --- | --- | --- |
| 1 / `feature/estabilidad` | Auditar brechas en gestión de farmacias/cuenta y recuperación de empleados; validar pedidos múltiples, cancelación, restitución única, logística y seguridad; preparar APK release firmado | No rehacer altas/edición de catálogo, lotes, correlativos, unidad ni historial ya PROD. Reglas e índice publicados no son tarea pendiente. Cerrar brechas con emuladores y evidencia física autorizada |
| 2 / `feature/funcionalidades` | Diseñar offline durable, FCM, persistencia de sesión/carrito, PDF, reconexión, rendimiento físico, README/documentación técnica | Reutilizar checkout pendiente SQLite; avisos locales no equivalen a FCM. Definir reintentos/propiedad/cierre de sesión. No tocar FEFO o devoluciones unilateralmente |
| 3 / `feature/diseno-ui` | Retirar banner técnico para producción, fotografías/banner comercial, tarjetas/formularios/estados vacíos, encabezados/navegación, pantallas pequeñas, icono/splash, CSV y pruebas visuales de cuatro roles | Usar tema/componentes existentes. CSV requiere contrato de datos con integrante 1. No alterar permisos, importes, rutas de datos ni lógica comercial al retocar UI |

Detalle en [estabilidad](roles/ESTABILIDAD.md), [funcionalidades](roles/FUNCIONALIDADES.md), [diseño](roles/DISENO_UI.md). «Pendiente» exige inspección previa: extender lo existente antes de crear servicios duplicados.

## Archivos compartidos y coordinación

| Superficie | Responsable principal | Coordinación necesaria |
| --- | --- | --- |
| `pubspec.yaml`, `pubspec.lock`, `functions/package*.json` | Integrador designado por el equipo | Registrar dependencia y motivo antes de agregarla; una sola resolución de lockfile |
| `lib/main.dart`, `firebase_environment.dart` | Integrador | Integrante 2 propone inicialización FCM/offline; 3 propone banner/splash. Acordar cambios independientes antes de editar |
| `pharma_service.dart`, `services/pharma/`, `domain/`, repositorios/datasources/mappers comerciales | Integrante 1 | Integrante 2 acuerda persistencia/reintentos y 3 usa contratos de lectura existentes |
| `cart_service.dart`, `sync_service.dart`, `notification_service.dart`, checkout pendiente | Integrante 2 | Integrante 1 revisa autorización/idempotencia; 3 coordina UI/estados |
| `screens/shared/`, widgets de pedido, navegación, `theme/`, assets | Integrante 3 | 1/2 acuerdan mensajes, acciones y estados antes de modificar componentes compartidos |
| `firestore*.rules`, `firestore.indexes.json`, `firebase*.json`, `functions/src/` | Integrante 1 + revisión del integrador | Todo cambio transversal requiere contrato y pruebas; ningún despliegue implícito |
| README y documentación técnica general | Integrante 2 | Cada integrante agrega su evidencia propia a PROGRESO; revisión de coherencia antes del PR |
| `docs/colaboracion/`, AGENTS.md | Integrador y responsables de cada fila | No reemplazar avances ajenos; actualizar propietario/estado de la tarea concreta |

Un responsable principal coordina, no autoriza a sobrescribir trabajo ajeno. Registrar un contrato antes de implementar si una tarea cruza límites; si no hay acuerdo, avanzar solo en la parte independiente.

## Contratos de integración por acordar

| Contrato | Participantes | Contenido mínimo / condición de inicio |
| --- | --- | --- |
| Offline y acciones remotas | 2 propone, 1 revisa, 3 presenta estados | Operaciones permitidas offline, almacenamiento por UID/farmacia, clave idempotente, conflictos, reconexión, cierre de sesión; no prometer compra confirmada desde caché |
| Inicialización y navegación | 2 + 3, integrador consolida | Hooks de arranque, permisos, rutas y visibilidad del banner; conservar entorno Firebase/API |
| PDF y CSV | 2/PDF + 3/CSV, 1 revisa datos | Fuente, columnas, moneda/fechas, campos históricos, acceso por rol y salida sin datos privados ajenos |
| Nuevos servicios/dependencias/reglas | Responsable interesado + 1 + integrador | API, migración si aplica, reglas restrictivas, pruebas y aprobación separada de cualquier publicación |

Formato de propuesta: tarea, autor, archivos compartidos, entradas/salidas, errores, compatibilidad, pruebas y dependencias. Anotar el acuerdo en este archivo o enlazar una sección del PR antes de implementar.

## Secuencia

### Contrato del Bloque 2 de estabilidad (04/12/2026)

Responsable: integrante 1, `feature/estabilidad`, autorizado por el usuario para completar administración de farmacias. Reutilizar `AdminUserFormScreen` y gestión de usuarios; cambios de presentación limitados a los campos comerciales y consulta de pedidos de este bloque. Sin cambios de tema, navegación global, offline, FCM, CSV/PDF o dependencias de compañeros.

El guardado administrativo actualiza en una transacción `usuarios` y `farmacia_cliente`, conservando `estado` y `tiene_deuda_vencida` coherentes, NIT y vínculo inmutables. Registrar un evento inmutable en `farmacia_cliente/{id}/historial_comercial/{evento}`; `usuarios.ultimo_cambio_comercial` contiene solo la referencia lógica `{farmacia_id, evento_id}` necesaria para que las reglas validen el par sin consultar colecciones. No agregar una segunda fuente de estado de cuenta. El motivo es obligatorio para guardar cambios administrativos. El cliente no puede escribir esos campos ni eventos. `setDebtStatus` sigue siendo demo. Conservar `orders.js` y comprobar rechazo por cualquiera de las dos banderas existentes. Publicación de reglas y prueba física quedan pendientes de autorización; ningún despliegue forma parte del bloque.

Excepción de interfaz justificada dentro del mismo bloque: el perfil cliente real presenta estado comercial de solo lectura; el interruptor de simulación queda solo en demo. La sesión observa exclusivamente el estado comercial auditado del usuario para reflejar regularizaciones sin tocar la persistencia de sesión, carrito u offline asignada al integrante 2.

1. Revisar diferencias locales y fijar base común con correcciones ya verificadas + esta documentación; conservar índice local.
2. Crear ramas desde ese SHA y registrar responsables; iniciar contratos transversales.
3. PR pequeños con pruebas por alcance; integrar uno por vez, actualizar las otras ramas y verificar regresiones.
4. Reservar pruebas físicas de datos/escrituras para sesiones expresamente autorizadas; registrar evidencia sin secretos. No elevar AUTO a PROD por un merge.
5. Preparar release tras validar integraciones y los cuatro roles; publicación y firma requieren coordinación y custodia separadas.
