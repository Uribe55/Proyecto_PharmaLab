# Contratos y pendientes de integración

## Banner por entorno

Responsables: integrador y Funcionalidades para el punto de entrada, Diseño UI para `lib/widgets/environment_diagnostics_banner.dart`. El código actual muestra el banner para toda sesión autenticada. `main.dart` inicializa Firebase real, `main_demo.dart` llama directamente a la aplicación sin inicializar Firebase y `main_emulator.dart` llama a `FirebaseEnvironment.initializeEmulators` antes de arrancar. Ningún punto de entrada cambia en esta entrega.

Tras el acuerdo, sustituir únicamente el bloque del aviso en el `builder` de `PharmaLabApp`. Pasar el entorno efectivo: emulador explícito cuando `FirebaseEnvironment.emulatorOrdersEnabled` esté activo, producción cuando `service.usesFirebase` sea verdadero y demo en el arranque local explícito. Pasar `service.isLoggedIn` como `signedIn`. El componente siempre oculta el banner en producción. `PHARMALAB_SHOW_DIAGNOSTICS=false` permite ocultarlo también en demo y emulador. Conservar el Navigator, los mensajes operativos de cada pantalla y toda inicialización. Probar las tres entradas sin escrituras reales. El aviso amarillo de producción sigue visible hasta que se integre el punto de inserción.

## CSV de pedidos demo

La acción existe en **Administrador → Panel → Ventas** en Android. Requiere una cuenta administradora local y el origen `DashboardOrigin.local`. La acción permanece oculta con Firebase o con `localFallback`. Android abre el selector de documentos del sistema y guarda en el directorio que el usuario elija. El canal nativo recibe exclusivamente el nombre y los bytes producidos en Dart.

| Parte del contrato | Implementación demo |
| --- | --- |
| Filas | Una por pedido individual ya leído por el panel local. Incluye todos los estados |
| Período | Fecha de creación dentro del período inclusivo seleccionado. `BoliviaTime.fromInstant` convierte el instante local de la fuente demo a Bolivia (UTC−04:00) antes de filtrar y serializar |
| Columnas | `pedido;fecha_creacion_bolivia;estado;lineas;unidades;importe_bob;fuente_importe` |
| Importe | BOB con punto decimal y dos decimales. Se conserva el importe declarado si existe. Si hay líneas históricas pero falta el importe declarado, el archivo identifica el subtotal calculado a partir de ellas |
| Ausencias | Se excluyen fechas desconocidas porque no se puede confirmar su pertenencia al período. Las celdas de cantidades e importe quedan vacías si falta su fuente |
| Archivo | `pharmalab-demo-pedidos_AAAA-MM-DD_AAAA-MM-DD.csv`, UTF-8 con BOM, punto y coma, CRLF y comillas escapadas. Las cadenas con un prefijo interpretable como fórmula llevan apóstrofo |
| Destino | Selector de documentos Android, con cancelación silenciosa y aviso si falla la generación o la escritura |
| Campos omitidos | Nombres de personas o farmacias, direcciones, teléfonos, notas e identificadores internos |

Antes de habilitar datos reales, Estabilidad debe aprobar la fuente, el rol, la política de alcance y la interpretación de históricos incompletos. Funcionalidades debe coordinar las convenciones de fecha, moneda y columnas con PDF. El integrador debe revisar la salida por plataforma y el alcance de las pruebas. Las fechas remotas del dashboard ya están normalizadas como hora de pared y requieren su propio adaptador a la entrada del serializador. El contrato demo no concede acceso adicional ni autoriza exportar desde producción.

## Activos y plataformas

- Las fotografías e ilustraciones proceden de los recursos versionados. Para asociar otras presentaciones, el equipo debe aportar fotografía, marca/envase y procedencia. Se usa el marcador «Sin foto» cuando se conoce una discrepancia.
- iOS conserva sus iconos corporativos existentes. La prueba de compilación y lanzamiento de iOS requiere Xcode en macOS.
- El integrador debe resolver las versiones del SDK Flutter, Android Gradle Plugin y el lockfile de forma conjunta. El diff previo del lockfile pertenece a la copia local y se excluye de la entrega UI.
- Para revisar en `main`: comprobar la base, inspeccionar los commits de UI y las superficies comunes (tema, navegación, dashboard, arranque nativo). Ejecutar primero toda la suite demo y las pruebas de emulador aplicables. Integrar y publicar solo con autorización. Los cambios de Firebase, Render, FCM y datos existentes quedan fuera de esta integración de UI.
