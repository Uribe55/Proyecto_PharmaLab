# Funcionalidades locales: sesión, offline, PDF, modos y FCM

Documento de la rama `feature/funcionalidades`. Describe lo implementado y lo
que todavía requiere validación física, publicación o redespliegue. No
sustituye la evidencia PROD registrada en
[PROGRESO](colaboracion/PROGRESO.md).

## Alcance implementado

| Bloque | Archivos principales | Resultado |
| --- | --- | --- |
| Restauración de sesión | `lib/services/pharma/authentication.dart`, `lib/screens/bootstrap_screen.dart`, `lib/screens/role_home.dart` | Al arrancar se relee el perfil. Sin red, un repartidor previamente validado puede reabrir su módulo con el perfil local. |
| Perfil offline del repartidor | `lib/data/datasources/session_profile_store.dart` | Perfil mínimo por UID con vigencia de 72 horas. Solo se guarda para repartidores con `employeeId`; no incluye farmacias, deudas, contraseñas ni credenciales. |
| Carrito persistente | `lib/data/datasources/cart_store.dart`, `lib/services/cart_service.dart` | El carrito se guarda por UID en SQLite y se restaura al volver a iniciar sesión con la misma cuenta. |
| Offline durable del repartidor | `lib/data/datasources/offline_action_store.dart`, `lib/services/sync_service.dart`, `lib/services/connectivity_monitor.dart` | Las transiciones se guardan antes de enviarse, se reproducen al reconectar y conservan conflictos entre reinicios. |
| Notificaciones FCM (cliente) | `lib/services/push_service.dart`, `lib/services/fcm_device_registry.dart`, `lib/services/notification_service.dart` | Registro por FID, vínculo exclusivo con la cuenta, mensajes en primer plano, historial persistente por UID y campana con contador. |
| Emisor FCM (backend) | `functions/src/notifications.js`, `functions/src/http_app.js`, `functions/src/server.js` | Outbox persistente, deduplicación por evento, envío con Firebase Admin, reintentos controlados y tolerancia a fallos. |
| Comprobante PDF | `lib/services/receipt_service.dart`, `lib/screens/cliente_farmacia/order_tracking_screen.dart` | PDF con logo, fuente Unicode Noto Sans y datos históricos. No consulta catálogo ni Internet. |
| Modos de ejecución | `lib/services/firebase_environment.dart`, `lib/main.dart`, `README.md` | Bloqueo de arranque si se intenta Spark directo con configuración de Render y confirmación explícita para Spark. |
| Reglas | `firestore.rules`, `firestore.render.rules` | Colección `dispositivos_fcm` con acceso exclusivo del UID propietario. Preparadas, **no publicadas**. |
| Pruebas | `test/*`, `functions/test/*` | Cobertura de stores, sesión, cola, PDF, modos, historial, emisor y reglas. |

## Persistencia local

### Carrito

- Archivo SQLite: `pharmalab_cart.db`.
- Tabla `cart(uid TEXT PRIMARY KEY, items TEXT NOT NULL)`.
- `items` es un JSON con `quantity` y el producto serializado.
- `CartService` mantiene el estado en memoria para que la UI siga siendo
  síncrona. `attachStore()` se llama solo en los puntos de entrada reales.
- Al cambiar de UID se vacía la vista y se carga la fila del nuevo UID.

### Perfil de sesión offline

- Archivo SQLite: `pharmalab_session.db`.
- Guarda `uid`, rol, nombre, correo, teléfono, `employeeId` y `validatedAt`.
- Solo se escribe para `repartidor` con `employeeId` válido.
- Vigencia: **72 horas** desde la última validación exitosa con el servidor.
- Al restaurar se exige que el UID de Auth coincida y que el perfil esté
  vigente. Si no, se vuelve al inicio de sesión.
- Sin red no se permiten escrituras remotas hasta revalidar identidad, rol,
  estado y permisos. Las operaciones pendientes se conservan aunque falle la
  revalidación, aisladas por UID.

### Cola de entregas

- Archivo SQLite: `pharmalab_offline.db`.
- Tabla `pending_delivery_actions` con `uid`, `order_number`, `action`,
  `created_at`, `delivery_id`, `remote_state`, `schema_version`, `reason`,
  `note`, `attempts`, `last_error` y `conflict`.
- Migración v1 → v2 añade `conflict`; los conflictos sobreviven al reinicio.
- Al reconectar, `SyncService.sync()` lee `entregas/{deliveryId}` antes de
  escribir:
  - si el servidor ya está en el estado destino, la acción se considera
    aplicada;
  - si la entrega está cerrada con otro estado, se marca conflicto;
  - si no hay red, se conserva y se reintenta después.
- La UI muestra «Pendiente de sincronizar», «Reintento pendiente» o
  «Conflicto de sincronización», con acciones «Sincronizar ahora» y
  «Descartar». Las acciones normales se ocultan mientras hay un pendiente.
- `SyncService` aborta si cambia el UID de la sesión.

### Historial de notificaciones

- Archivo SQLite: `pharmalab_notifications.db`.
- Tabla `notification_history(uid, order_number, status, message, created_at,
  read)`, con índice por UID y fecha.
- Se conservan hasta 100 avisos por UID en disco y 50 en memoria.
- `NotificationService.bindUser(uid)` aísla la vista por cuenta y restaura el
  historial al volver a iniciar sesión.
- La campana del encabezado muestra el contador de no leídos y abre
  `NotificationHistoryScreen`, que marca todo como leído al entrar.

## Comprobante PDF

- Se genera en memoria con `pdf` y se comparte con `share_plus` desde un archivo
  temporal (`path_provider`).
- Usa `recordedTotal`, las líneas y las fechas del pedido. No consulta precios
  actuales ni stock.
- Inserta `assets/images/PharmaLab_logo.svg` conservando su proporción y sin
  depender de Internet.
- Usa **Noto Sans** (Regular y Bold) con licencia OFL incluida en
  `assets/fonts/OFL.txt`. El tema Unicode cubre acentos y símbolos de moneda; si
  la fuente no carga, cae a la fuente por defecto sin romper el documento.
- Solo está disponible en el seguimiento del pedido propio del cliente, que ya
  valida `OrderPolicy.canRead` y la farmacia de la sesión.
- El documento indica que no es una factura fiscal.

## Modos de ejecución

`ExecutionMode` distingue:

- **Render**: API externa configurada con `PHARMALAB_API_URL`. Es el modo
  recomendado para producción.
- **Spark directo**: Firestore desde el cliente, sin API. Requiere confirmación
  explícita con `PHARMALAB_ALLOW_SPARK=true`.
- **Demo/emulador**: datos locales o emuladores.

Si `PHARMALAB_DEPLOYMENT` corresponde a Render y la app arranca como Spark
directo sin confirmación, se muestra una pantalla de configuración y se bloquea
la operación. El banner de tres estados informa del modo activo. No se sugiere
publicar reglas Spark para producción.

Comando oficial:

```powershell
flutter run -t lib/main.dart --dart-define=PHARMALAB_API_URL=https://pharmlab-api.onrender.com
```

## FCM

### Cliente

- `firebase_messaging` 17.1.0 usa la API vigente `register()` /
  `onRegistered`; `getToken()` queda solo para la prueba manual en debug.
- Cada cuenta conserva su propio documento `dispositivos_fcm/{fid}__{uid}` con
  `uid`, `fid`, `activo`, `plataforma` y `actualizado`. El documento histórico
  `dispositivos_fcm/{fid}` se mantiene por compatibilidad con emisores previos.
  Así, un cierre de sesión sin Internet no impide que otra cuenta registre la
  misma instalación.
- Una instalación activa queda vinculada a una sola cuenta. Al cambiar de
  usuario se desactiva el vínculo anterior antes de registrar el nuevo; al
  cerrar sesión se desactiva mientras Auth sigue válido y se borran los avisos
  locales.
- Los mensajes son **solo de datos**: Android no muestra nada por sí solo. El
  UID vinculado se persiste en `PushBindingStore`; tanto el primer plano como el
  isolate de segundo plano comparan `data.uid` con ese valor antes de crear la
  notificación o guardar el historial. Un mensaje de la cuenta A no se muestra
  en la cuenta B ni después de un cierre de sesión offline.
- En debug, el historial permite copiar el FID y el token FCM. Nunca se escriben
  en logs ni se muestran en producción.

### Emisor backend

- `functions/src/notifications.js` escribe en `notificaciones_outbox` dentro de
  la misma transacción comercial mediante `beforeCommit`, no después del commit.
  Un fallo de la transacción no deja aviso huérfano.
- El ID del evento combina un `sha256` determinista de pedido, estado y UID con
  una clave de ocurrencia temporal, por lo que un reintento no duplica el aviso
  pero una transición legítima repetida sí genera uno nuevo.
- Estados: `pendiente` → `enviando` → `enviado` o `fallido`. Los reclamos en
  `enviando` vencidos (más de 120 s, por suspensión o reinicio de Render) se
  devuelven a `pendiente` dentro de una transacción.
- Máximo 5 intentos con espera exponencial (1 min, 2 min, 4 min, 8 min…)
  limitada a 1 hora.
- El dispatcher revisa cada 30 segundos y se ejecuta también tras cada acción.
- Envía mensajes data-only con `messaging.send({fid})` solo a dispositivos
  `activo == true` del UID destinatario. Si una instalación tiene el documento
  histórico y el documento por cuenta, se envía una sola vez por FID.
- Si FCM informa un token/FID inválido, el dispositivo se desactiva.
- Sin dispositivos, el evento se marca `enviado` con detalle
  `sin_dispositivos`; un fallo de FCM no bloquea la respuesta HTTP.
- Dependencias: `firebase-admin ^14.5.1` y `firebase-functions ^7.4.0` (Node 22).

### Reglas preparadas

`dispositivos_fcm/{fid}` permite:

- `get` solo al UID dueño;
- `create` solo con `uid == request.auth.uid`, `activo == true`, plataforma
  válida y `actualizado == request.time`;
- `update` al dueño sin cambiar `uid`; una instalación **inactiva** puede
  reasociarse a otra cuenta, pero una activa nunca;
- `delete` solo al dueño;
- `list` denegado.

No se publicaron. El backend usa Firebase Admin y no depende de estas reglas.

## Verificación automatizada

Ejecutado en la rama `feature/funcionalidades`:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --dart-define=PHARMALAB_API_URL=https://pharmlab-api.onrender.com
```

Resultado:

- `flutter analyze`: sin observaciones.
- `flutter test`: **276 pruebas aprobadas** (base previa: 234).
- Backend (`npm --prefix functions test` con emuladores Auth, Firestore y
  Functions): **67 pruebas aprobadas**.
- Reglas Spark/logística (`admin_inventory`, `client_tracking`, `employees`,
  `logistics`, `spark_checkout`): **117 pruebas aprobadas**.
- Reglas Render (`INVENTORY_RENDER=1`, `PHARMALAB_EMPLOYEE_RULES=render`):
  **33 pruebas aprobadas**.
- APK debug compilado con la URL de Render.

Esto es evidencia **AUTO** local. No certifica recepción FCM real, rendimiento
con datos de producción ni servicios desplegados.

## Resultado físico reportado (04/12/2026)

En un teléfono Android con la URL de Render se verificaron: restauración de la
sesión del repartidor sin Internet tras detención forzada, recuperación de
entregas locales, operaciones offline, estado pendiente de sincronización,
sincronización al reconectar, actualización de estado desde el cliente, pedidos
múltiples por Render, PDF con logo oficial e importes correctos y permisos/canal
de notificaciones habilitados.

Caso principal: `PED010`, dos productos, 25 unidades comerciales, `Bs 4.100,00`,
ciclo completo hasta `Entregado`. El comprobante PDF fue revisado
satisfactoriamente.

## Prueba manual en dispositivo

1. Iniciar sesión, agregar productos y cerrar por completo la app. Volver a
   abrir: la sesión y el carrito deben restaurarse con la misma cuenta.
2. Cerrar sesión e iniciar con otra farmacia: el carrito debe aparecer vacío.
3. Con el repartidor, activar «Modo sin conexión», registrar una entrega y
   cerrar la app. Al reabrir, la entrega debe seguir pendiente.
4. Recuperar la red y sincronizar. Verificar en Firestore que la entrega cambió
   una sola vez y que la cola local quedó vacía.
5. Repetir con una entrega ya cerrada en el servidor: debe aparecer como
   conflicto y no duplicar la transición.
6. Abrir un pedido propio y compartir el comprobante PDF. Revisar importes,
   logo, acentos y símbolos de moneda sin conexión.
7. Arrancar con la configuración de Render y verificar que el banner indica el
   modo correcto y que no se ofrece Spark directo.

### Guía FCM desde Firebase Console

Requisitos: dispositivo o emulador con Google Play, app debug instalada,
notificaciones permitidas y el backend con el emisor desplegado.

1. Iniciar sesión en la app y abrir **Notificaciones**.
2. En debug, pulsar el icono de llave y copiar el **token FCM**. El icono de
   huella copia el FID.
3. En Firebase Console → **Messaging** → **Send test message**, pegar el token.
4. Enviar un mensaje **solo con datos** (sin bloque de notificación): añadir
   `uid` con el UID de la cuenta en sesión, `titulo`, `mensaje` y
   `pedido_numero`. No usar `notification.title`/`notification.body`, porque
   Android mostraría el aviso sin la verificación de cuenta del cliente.
5. Verificar:
   - primer plano: notificación local y aviso en el historial;
   - segundo plano: notificación local creada por la app tras verificar el UID;
   - app cerrada: igual que en segundo plano, sin avisos de otras cuentas.
6. Probar con otra cuenta en la misma instalación: el mensaje dirigido al UID
   anterior no debe mostrarse ni guardarse.

Para el flujo real (sin pasos manuales), el backend encola el evento tras una
creación, aprobación, asignación o transición y lo envía al FID activo del UID
destinatario.

## Límites y pendientes

- No se desplegaron reglas, índices, Render ni funciones.
- No se modificaron datos reales durante la validación local.
- El emisor FCM requiere **redesplegar Render** con las dependencias nuevas
  (`firebase-admin 14.5.1`, `firebase-functions 7.4.0`) y Node 22.
- La colección `notificaciones_outbox` se crea con el primer evento; conviene
  añadir un índice TTL o una limpieza periódica si el volumen crece.
- Los cambios están en un commit local de `feature/funcionalidades`; no se hizo
  push, merge ni despliegue.
- La entrega FCM real con app cerrada, la caducidad física de sesión y la
  comparación del ruleset remoto con los archivos locales siguen pendientes.
