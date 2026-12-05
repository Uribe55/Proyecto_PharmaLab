# PharmaLab

Aplicación Flutter para la gestión de pedidos y entregas de una distribuidora
de insumos y equipos de laboratorio. Cubre los roles administrador, vendedor,
repartidor y farmacia cliente.

## Requisitos

- Flutter estable con Dart `^3.13.5`.
- Android Studio / SDK para ejecutar en emulador o teléfono.
- Firebase configurado (`google-services.json`, `firebase_options.dart`).
- Opcional: Firebase Emulator Suite para desarrollo sin datos reales.

```powershell
flutter pub get
flutter analyze
flutter test
```

## Entradas de la aplicación

| Comando | Entorno |
| --- | --- |
| `flutter run -t lib/main.dart` | Firebase real en modo Spark directo (desarrollo). |
| `flutter run -t lib/main.dart --dart-define=PHARMALAB_API_URL=https://pharmlab-api.onrender.com` | Firebase real con pedidos por el backend Render. **Comando recomendado para producción.** |
| `flutter run -t lib/main_emulator.dart` | Firebase Emulator Suite; host configurable con `--dart-define=EMULATOR_HOST=...`. |
| `flutter run -t lib/main_demo.dart` | Datos locales de demostración, sin Firebase. |

### Modos de ejecución y protección

- **Render**: define `PHARMALAB_API_URL`. El cliente no escribe pedidos
  directamente; el backend aplica FEFO, transacciones y contadores.
- **Spark directo**: sin API. Es el modo de desarrollo por defecto. La app
  muestra una advertencia visible porque no debe usarse para producción.
- **Emulador**: `lib/main_emulator.dart`; datos ficticios y servicios locales.

Si un build declara `--dart-define=PHARMALAB_DEPLOYMENT=render` pero omite
`PHARMALAB_API_URL`, la aplicación bloquea el pedido directo y muestra una
pantalla de configuración. Para habilitar Spark en un entorno controlado se
requiere `--dart-define=PHARMALAB_ALLOW_SPARK=true`; no se debe usar en
producción.

`lib/main.dart` restaura la sesión de Firebase Auth si existe; si no, muestra
el acceso. Las pruebas de widgets usan el modo local y no inicializan Firebase.

## Funcionalidades principales

- Catálogo, categorías, lotes y control FEFO/FIFO con transacciones.
- Checkout idempotente con intento persistido por UID.
- Pedidos, aprobación, asignación, entrega, cancelación y restitución de stock.
- Historial del cliente y seguimiento con datos históricos.
- Carrito persistente por UID en SQLite.
- Cola offline durable del repartidor con reconciliación de estado.
- Perfil offline mínimo del repartidor con vigencia de 72 horas.
- Notificaciones FCM con registro por FID, historial por UID y emisor backend
  con outbox y reintentos (requiere redespliegue de Render).
- Comprobante PDF del pedido propio con logo y fuente Unicode.
- Modos de ejecución con bloqueo de Spark directo accidental.

## Estructura

| Ruta | Contenido |
| --- | --- |
| `lib/models/` | Productos, usuarios, farmacias, pedidos y ciclo de vida. |
| `lib/domain/` | Políticas de negocio, inventario y numeración. |
| `lib/data/` | Fuentes Firestore/SQLite, repositorios y mapeos. |
| `lib/services/` | `PharmaService`, carrito, sincronización, notificaciones, PDF. |
| `lib/viewmodels/` | Estado reactivo de pantallas. |
| `lib/screens/` | Interfaces por rol y pantallas compartidas. |
| `lib/widgets/`, `lib/theme/` | Componentes y estilo. |
| `functions/` | API Node.js y adaptadores de emulador. |

## Documentación

- [Progreso y evidencia](docs/colaboracion/PROGRESO.md)
- [Plan de trabajo](docs/colaboracion/PLAN_TRABAJO.md)
- [Arquitectura](docs/colaboracion/ARQUITECTURA.md)
- [Modelo de datos](docs/colaboracion/MODELO_DATOS.md)
- [Reglas de negocio](docs/colaboracion/REGLAS_NEGOCIO.md)
- [Pruebas y entornos](docs/colaboracion/PRUEBAS.md)
- [Sesión, carrito, offline, FCM y PDF](docs/FUNCIONALIDADES_SESION_OFFLINE_FCM_PDF.md)

## Límites

El repositorio no despliega reglas, índices, Render ni FCM por sí solo. El
emisor FCM está implementado en `functions/`, pero requiere redesplegar Render
con las dependencias nuevas. Las pruebas automatizadas no sustituyen la
validación en teléfono físico. No usar datos reales en pruebas de desarrollo.
