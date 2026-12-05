# Integrante 2: funcionalidades

Rama `feature/funcionalidades`, desde el SHA común. Leer [plan](../PLAN_TRABAJO.md), [arquitectura](../ARQUITECTURA.md) y [progreso](../PROGRESO.md).

## Punto de partida

Hay caché Firestore y un intento de checkout persistido por UID en SQLite. El carrito permanece en memoria, la cola SyncService es demo y los avisos no son FCM. No reemplazar el checkout idempotente ni presentar esas piezas como offline general terminado.

## Estado implementado en esta rama

Evidencia AUTO local: `flutter analyze` limpio, **276 pruebas Flutter**,
**67 pruebas de backend**, **117 de reglas Spark/logística** y **33 de reglas
Render**. APK debug compilado con la URL de Render. Validación física parcial:
sesión offline, cola, sincronización, PDF y canal Android (caso `PED010`);
entrega FCM real con app cerrada sigue pendiente.

1. **Sesión offline**: `BootstrapScreen` restaura Firebase Auth y relee
   perfil/farmacia. Un repartidor previamente validado conserva un perfil local
   mínimo por 72 h, sin farmacias, deudas ni credenciales.
2. **Carrito**: `SqliteCartStore` persiste por UID y `CartService` restaura al
   iniciar sesión. No se comparte entre cuentas.
3. **Offline**: `SqliteOfflineActionStore` + `SyncService` guardan
   transiciones, reconcilian el estado remoto y conservan conflictos entre
   reinicios. La UI muestra pendiente, reintento o conflicto y oculta acciones
   normales mientras exista uno.
4. **FCM cliente**: `PushService` registra el FID y lo vincula a una sola cuenta
   con un documento por cuenta (ID compuesto), de modo que un cierre de sesión
   sin red no bloquea a la siguiente cuenta. Los mensajes son data-only y el UID
   persistido se verifica antes de mostrar o guardar un aviso. La campana abre el
   historial por UID.
5. **FCM backend**: `functions/src/notifications.js` escribe el outbox dentro de
   la transacción comercial, deduplica por ocurrencia, recupera reclamos varados,
   reintenta de forma controlada y envía data-only una sola vez por FID.
6. **PDF**: `ReceiptService` genera el comprobante con logo SVG, Noto Sans y
   datos históricos, sin Internet ni catálogo.
7. **Modos**: `ExecutionMode` bloquea el arranque Spark directo accidental y
   exige confirmación explícita; el banner informa el modo activo.

Detalle y límites en
[FUNCIONALIDADES_SESION_OFFLINE_FCM_PDF.md](../../FUNCIONALIDADES_SESION_OFFLINE_FCM_PDF.md).

## Pendientes

1. Validar entrega FCM real en primer/segundo plano y app cerrada, incluido el
   rechazo de avisos de una cuenta anterior tras logout sin red.
2. Verificar físicamente la caducidad de la sesión offline (72 h) y los
   conflictos de sincronización no ejercitados.
3. Redesplegar Render con `firebase-admin 14.5.1`, `firebase-functions 7.4.0` y
   Node 22.
4. Publicar las reglas con `dispositivos_fcm` solo con autorización expresa y
   tras comparar el ruleset vigente.
5. Medir rendimiento Android físico con datos representativos.
6. Mantener sin cambios el checkout idempotente, FEFO, transacciones y
   catálogo/historial ya PROD.

Responsabilidad principal: carrito, sincronización, notificaciones, persistencia local y PDF. Registrar contrato antes de tocar main, dependencias, gateway, reglas o backend. FCM puede requerir servicios externos: preparar cambios locales revisables; publicación requiere autorización separada. No rehacer catálogo/historial ya PROD ni cambiar FEFO, transacciones o idempotencia unilateralmente.

Aceptar con pruebas de aislamiento, reinicio, recuperación y ausencia de duplicación. Registrar AUTO y PROD por separado y actualizar solo avances propios.
