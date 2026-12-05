# Cambios de interfaz de PharmaLab

## Cliente y catálogo

`product_card.dart`, `quantity_stepper.dart`, `home_screen.dart`, `catalog_screen.dart`, `section_header.dart` y `order_history_screen.dart` mantienen alturas naturales y acciones navegables. La cuadrícula reduce columnas al ampliar texto. Se conservan callbacks, límites de cantidad, precio y unidad comercial. El historial distingue importe ausente y ajusta el pie de tarjeta por ancho.

`product_image.dart` mantiene los recursos locales y usa un marcador legible cuando falta fotografía. Las fotos de comprimidos tienen comprobaciones de dosis y de presentaciones explícitamente incompatibles. `category_card.dart` usa las ilustraciones SVG existentes de reactivo, inmunología, microscopio e insumos cuando no hay una imagen propia de la categoría. El banner de inicio reutiliza el microscopio y conserva la acción Explorar catálogo.

## Operación y administración

- `order_list_tile.dart` presenta el número, estado, farmacia, fecha, unidades e importe histórico. `status_chip.dart` permite crecer a la etiqueta del estado.
- `delivery_card.dart` muestra referencias, estado legible, dirección, fechas, productos y cantidades registradas. Los campos ausentes conservan su significado. `remote_logistics_screen.dart` presenta errores, filtros sin resultados e historial vacío con mensajes distintos.
- `dashboard_kpi_card.dart` y `dashboard_layout.dart` desarrollan la jerarquía de los KPI y evitan reducir tipográficamente importes largos. `admin_dashboard_screen.dart` deja crecer los títulos y muestra la acción CSV demo en Ventas.
- `empty_state.dart`, operaciones compartidas, pedidos remotos del vendedor, usuarios y pedidos administrativos presentan los vacíos con el contexto del flujo. Se evita etiquetar como «sin resultados» una consulta administrativa que falló.
- `admin_users_screen.dart` sitúa Nuevo usuario al comienzo del contenido desplazable y mantiene su ruta. Los shells y sus destinos se conservan.
- `app_header.dart` y `client_header.dart` comparten la composición manteniendo los avatares por rol. `staff_filter_chip.dart` expone la selección y un mínimo táctil de 48 px.
- `app_text_field.dart` aporta etiquetas semánticas y un marcador opcional de obligatoriedad. Login, registro y formularios administrativos marcan campos con validación existente. El tema permite varias líneas de error, con contraste reforzado para estados y etiquetas.

## Diagnóstico, identidad nativa y exportación

- `environment_diagnostics_banner.dart` contiene la política de visibilidad por entorno. El enganche de arranque queda listo para el integrador.
- Android mantiene el icono adaptativo y usa la geometría y los degradados originales en el recurso vectorial a partir de API 24. Los temas API 31 y los recursos antiguos usan el mismo fondo de arranque. iOS conserva AppIcon y usa el isotipo existente en la pantalla de lanzamiento a 1×, 2× y 3×.
- `admin_orders_csv.dart` y `demo_order_export_button.dart` generan CSV de pedidos ficticios. `ReportFileSaver.kt` y `MainActivity.kt` abren el selector de destino nativo. La autorización de fuentes reales se documenta en [pendientes](PENDIENTES_INTEGRACION.md).

## Pruebas e inventario de respaldo

Las regresiones nuevas están en `test/product_card_accessibility_test.dart`, `test/ui_cards_regression_test.dart`, `test/ui_form_accessibility_test.dart`, `test/ui_role_accessibility_test.dart`, `test/admin_orders_csv_test.dart` y `test/environment_diagnostics_banner_test.dart`. `test/product_image_test.dart` agrega casos de presentaciones incompatibles. `test/cliente_flow_test.dart`, `test/role_functional_fixes_test.dart` y `test/vendedor_flow_test.dart` ubican sus objetivos por contenido mientras el usuario se desplaza, para mantener las verificaciones de compra, selección, aprobación y asignación con listados de altura variable.

Los recursos nativos modificados están en `android/app/src/main/res/` y en `ios/Runner/Assets.xcassets/LaunchImage.imageset/`, junto al storyboard de lanzamiento iOS. Las fichas y archivos de evidencia locales están en `docs/diseno-ui/`. El lockfile previo conserva su resolución local.

## Inventario del ?rbol de trabajo

### Archivos editados de la entrega

- `android/app/src/main/kotlin/com/example/proyecto_final_movil/MainActivity.kt`
- `android/app/src/main/res/drawable-v21/launch_background.xml`
- `android/app/src/main/res/drawable/launch_background.xml`
- `android/app/src/main/res/mipmap-anydpi-v24/ic_pharmalab.xml`
- `docs/colaboracion/PLAN_TRABAJO.md`
- `docs/colaboracion/PROGRESO.md`
- `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage.png`
- `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@2x.png`
- `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@3x.png`
- `ios/Runner/Base.lproj/LaunchScreen.storyboard`
- `lib/screens/administrador/admin_catalog_maintenance_screen.dart`
- `lib/screens/administrador/admin_dashboard_screen.dart`
- `lib/screens/administrador/admin_employee_form_screen.dart`
- `lib/screens/administrador/admin_inventory_screen.dart`
- `lib/screens/administrador/admin_orders_screen.dart`
- `lib/screens/administrador/admin_user_form_screen.dart`
- `lib/screens/administrador/admin_users_screen.dart`
- `lib/screens/cliente_farmacia/catalog_screen.dart`
- `lib/screens/cliente_farmacia/home_screen.dart`
- `lib/screens/cliente_farmacia/order_history_screen.dart`
- `lib/screens/login_screen.dart`
- `lib/screens/register_screen.dart`
- `lib/screens/shared/order_operations_screen.dart`
- `lib/screens/shared/remote_logistics_screen.dart`
- `lib/screens/vendedor/remote_seller_orders_screen.dart`
- `lib/theme/app_theme.dart`
- `lib/widgets/app_header.dart`
- `lib/widgets/app_text_field.dart`
- `lib/widgets/category_card.dart`
- `lib/widgets/client_header.dart`
- `lib/widgets/dashboard/dashboard_kpi_card.dart`
- `lib/widgets/dashboard/dashboard_layout.dart`
- `lib/widgets/delivery_card.dart`
- `lib/widgets/empty_state.dart`
- `lib/widgets/order_list_tile.dart`
- `lib/widgets/product_card.dart`
- `lib/widgets/product_image.dart`
- `lib/widgets/quantity_stepper.dart`
- `lib/widgets/section_header.dart`
- `lib/widgets/staff_filter_chip.dart`
- `lib/widgets/status_chip.dart`
- `test/cliente_flow_test.dart`
- `test/product_image_test.dart`
- `test/role_functional_fixes_test.dart`
- `test/vendedor_flow_test.dart`

### Archivos nuevos

- `android/app/src/main/kotlin/com/example/proyecto_final_movil/ReportFileSaver.kt`
- `android/app/src/main/res/drawable-v24/pharmalab_icon_foreground.xml`
- `android/app/src/main/res/values-night-v31/styles.xml`
- `android/app/src/main/res/values-v31/styles.xml`
- `android/app/src/main/res/values/pharmalab_colors.xml`
- `docs/diseno-ui/AUDITORIA_FINAL.md`
- `docs/diseno-ui/CAMBIOS_IMPLEMENTADOS.md`
- `docs/diseno-ui/EVIDENCIAS.md`
- `docs/diseno-ui/GUIA_VERIFICACION_ANDROID.md`
- `docs/diseno-ui/PENDIENTES_INTEGRACION.md`
- `docs/diseno-ui/PRUEBAS_UI.md`
- `docs/diseno-ui/RESUMEN_ENTREGA.md`
- `docs/diseno-ui/evidencias/android-administrador-ventas.png`
- `docs/diseno-ui/evidencias/android-cliente-catalogo.png`
- `docs/diseno-ui/evidencias/android-icono.png`
- `docs/diseno-ui/evidencias/android-repartidor-entregas.png`
- `docs/diseno-ui/evidencias/android-splash.png`
- `docs/diseno-ui/evidencias/android-vendedor-pedidos.png`
- `docs/diseno-ui/evidencias/pedidos-demo-android.csv`
- `lib/utils/admin_orders_csv.dart`
- `lib/widgets/dashboard/demo_order_export_button.dart`
- `lib/widgets/environment_diagnostics_banner.dart`
- `test/admin_orders_csv_test.dart`
- `test/environment_diagnostics_banner_test.dart`
- `test/product_card_accessibility_test.dart`
- `test/ui_cards_regression_test.dart`
- `test/ui_form_accessibility_test.dart`
- `test/ui_role_accessibility_test.dart`

El cambio preexistente en `pubspec.lock` se conserva aparte.
