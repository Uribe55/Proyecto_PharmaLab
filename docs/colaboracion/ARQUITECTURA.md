# Arquitectura actual

## Aplicación

| Ruta | Responsabilidad |
| --- | --- |
| `lib/main.dart`, `lib/services/firebase_environment.dart` | Arranque Firebase y selección explícita de entorno/API |
| `lib/models/` | Productos, lotes, usuarios, farmacias, empleados, pedidos y ciclo de vida |
| `lib/domain/` | Políticas, numeración, inventario y contratos Spark de checkout/direcciones/aprobación |
| `lib/data/datasources/` | Lecturas/escrituras Firestore, gateway remoto, adaptadores demo y checkout pendiente |
| `lib/data/repositories/`, `lib/data/mappers/` | Contratos de acceso y conversión de documentos históricos |
| `lib/services/pharma_service.dart`, `lib/services/pharma/` | Servicio central con módulos `part` y estado compartido |
| `lib/services/employee_repository.dart`, `dashboard_repository.dart` | Empleados y agregación de dashboard |
| `lib/viewmodels/` | Estado reactivo de pantallas y suscripciones |
| `lib/screens/{administrador,vendedor,repartidor,cliente_farmacia,shared}/` | Interfaces por rol y operaciones compartidas |
| `lib/widgets/`, `lib/theme/`, `assets/` | Componentes, estilo y recursos visuales |

Se usan Material y `ChangeNotifier`; no migrar de arquitectura como parte de una tarea funcional. Versiones declaradas: Dart `^3.13.5`, Firebase Core/Auth/Firestore, `http`, `sqflite`, `cloud_functions`, `google_fonts`, `flutter_svg`, `fl_chart`. Los lockfiles fijan la resolución real; no actualizar dependencias incidentalmente.

## Datos y backend

El catálogo y el historial se leen por Firestore. `FirestoreOrderDataSource.watchOwnOrders` filtra `id_cliente`, ordena `fecha_pedido DESC` y usa una ventana acumulativa de 50 en 50. Los filtros de estado operan sobre la ventana cargada; no es paginación por cursor. Sus metadatos distinguen caché/servidor. `FirestoreOrderReader` abre el detalle y sus fuentes relacionadas sin convertir los precios históricos en precios actuales.

La confirmación puede usar el contrato Spark directo o el gateway externo según el entorno. La API HTTP está en `functions/src/{server,http_app}.js`; reutiliza `orders.js`, `inventory.js` y `order_actions.js`, valida identidad/propiedad y calcula importes en servidor. Firebase Admin exige verificar autorización en backend además de las reglas del cliente. `functions/src/index.js` conserva callables para emuladores. No trasladar escrituras privilegiadas a Flutter.

Reglas: `firestore.rules` y variante `firestore.render.rules`; configuraciones `firebase.json` y `firebase.render.json`. Las variantes no son intercambiables sin revisión del flujo de escritura. El usuario confirmó reglas publicadas, pero no aportó identificador/hash de la versión remota. No declarar una comparación byte a byte.

## Persistencia: límites presentes

- `CartService`: lista en memoria ligada al propietario; no prueba persistencia entre reinicios.
- `SyncService`: cola de demostración en memoria; rechaza operaciones remotas no habilitadas. No es una cola offline durable.
- `SqlitePendingCheckoutStore`: intento de checkout persistido por UID; no sustituye carrito ni sincronización general.
- `NotificationService`: avisos locales simulados mientras la aplicación funciona; no acredita FCM ni recepción con app cerrada.

Pruebas en `test/` y `functions/test/`; documentos de etapas en `docs/`. [Contratos de integración](PLAN_TRABAJO.md) para cualquier cambio transversal.
