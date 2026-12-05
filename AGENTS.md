# PharmaLab: instrucciones compartidas para agentes

Aplicación Flutter para pedidos y entregas de una distribuidora de insumos médicos. Leer primero [progreso vigente](docs/colaboracion/PROGRESO.md), [plan](docs/colaboracion/PLAN_TRABAJO.md) y el archivo del responsable en `docs/colaboracion/roles/`.

## Estado vigente: 04/12/2026

El usuario confirmó en teléfono físico con Firebase real: altas correlativas de productos y categorías, registro de lotes, edición de productos, eliminación de `unidadMedida` conservando `unidad_medida` e historial del cliente. También confirmó publicación de reglas actualizadas y creación manual del índice `pedidos: id_cliente ASC, fecha_pedido DESC`, con historial sin errores. No reimplementar estas funciones ni repetir su publicación como tarea pendiente.

Última validación automatizada (04/12/2026): `flutter analyze` sin observaciones; 276 pruebas Flutter, 67 de backend, 117 de reglas Spark/logística y 33 de reglas Render (493 automatizadas en total); `npm audit` y `npm audit --omit=dev` sin vulnerabilidades; APK debug compilada. Las pruebas físicas cubren sesión offline del repartidor, cola, sincronización, comprobante PDF y canal Android (caso PED010: 2 productos, 25 unidades, Bs 4.100,00, entregado). Siguen pendientes la entrega FCM real con la app cerrada, la caducidad física de sesión, los conflictos no ejercitados y la publicación/despliegue. Esto no certifica todos los flujos en producción. La nueva evidencia del usuario sustituye estados antiguos de «pendiente de publicación»; no implica que se haya comparado el ruleset remoto con cada archivo local.

## Arquitectura y tecnologías

- Dart/Flutter, Material, `ChangeNotifier`; `models/`, `domain/`, `data/{datasources,repositories,mappers}`, `services/`, `viewmodels/`, `screens/`, `widgets/`, `theme/` bajo `lib/`.
- `PharmaService` usa módulos `part` en `lib/services/pharma/`; conservar la arquitectura. `main.dart` inicializa Firebase real; pruebas sin Firebase usan datos demo.
- Firebase Auth/Firestore en Spark; API Node.js 22 en `functions/src/server.js` para Render con Firebase Admin, transacciones y verificación de tokens. `functions/src/index.js` conserva adaptadores callable de emulador. No asumir despliegue de Cloud Functions.
- Dependencias exactas en `pubspec.yaml`, `pubspec.lock` y `functions/package*.json`; incluye HTTP, SQLite, SVG, fuentes y gráficos. [Arquitectura](docs/colaboracion/ARQUITECTURA.md).

## Contratos que deben preservarse

- Roles: `administrador`, `vendedor`, `repartidor`, `cliente`. UID de Auth no equivale a ID de farmacia o empleado. Cliente solo accede a su farmacia; repartidor a entregas autorizadas.
- Colecciones y formatos en [modelo](docs/colaboracion/MODELO_DATOS.md). Inventario: `PROD###`, `CAT###`, `LOTE###`; farmacias `FARM###`, empleados `EMP###`. Pedidos/direcciones pueden tener ID interno aleatorio y número comercial `PED###`/`DIR###`; no renombrar históricos.
- Campo oficial del producto: `unidad_medida`. Leer `unidadMedida` por compatibilidad; jamás crear/actualizar su valor. Al editar, borrar el alias atómicamente conservando la unidad oficial.
- Conservar `firestore.indexes.json` y sus referencias en configuraciones Firebase: el índice manual también debe ser reproducible desde Git.
- FEFO para perecederos y FIFO cuando corresponda; excluir lotes inválidos, vencidos/inactivos/bloqueados. No confundir unidades comerciales, contenido por envase y unidades base.
- Mantener contadores atómicos, transacciones, claves idempotentes, snapshots históricos y restitución única de stock. No alterar estos contratos sin coordinación y pruebas. [Reglas de negocio](docs/colaboracion/REGLAS_NEGOCIO.md).

## Trabajo y seguridad

Usar la rama asignada desde el mismo commit base: `feature/estabilidad`, `feature/funcionalidades` o `feature/diseno-ui`. Antes de editar archivos compartidos, registrar responsable, contrato y dependencias en el plan. No modificar trabajo ajeno sin justificación y coordinación. No restaurar ni sobrescribir cambios locales preexistentes.

No desplegar reglas, índices, Render ni otros servicios; no modificar datos reales, crear claves, cambiar facturación, hacer push, crear ramas remotas o integrar merges sin autorización explícita. No debilitar reglas. No compartir tokens, contraseñas, cuentas de servicio, keystores ni `.env`. Usar proyectos `demo-*`, emuladores y datos ficticios. No ejecutar antiguas instrucciones de migración sobre producción por aparecer en `docs/`.

Cambios pequeños, UTF-8, formato Dart y lint existentes, componentes/tokens de `theme/` y `widgets/`; evitar refactorizaciones ajenas al objetivo. Actualizar solo las filas propias del progreso; cada afirmación debe distinguir inspección, prueba automatizada y prueba física.

## Comandos

```powershell
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d <ID> -t lib/main.dart
```

El último comando conecta con Firebase real: ejecutarlo solo para una prueba física autorizada. Conservar el `--dart-define=PHARMALAB_API_URL=...` aprobado si corresponde. Para desarrollo usar las entradas de emulador existentes, nunca cambiar producción silenciosamente. [Pruebas y entornos](docs/colaboracion/PRUEBAS.md), [protocolo Git](docs/colaboracion/PROTOCOLO_GIT.md).
