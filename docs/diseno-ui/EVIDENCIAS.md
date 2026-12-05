# Evidencia de Diseño UI

Registro del 05/12/2026 para el árbol de trabajo local de `feature/diseno-ui`, basado en `92e8306`. Los logs en `.dart_tool/` son artefactos locales. La validación automatizada usa fixtures demo o repositorios simulados.

| Prueba | Entorno y alcance | Evidencia |
| --- | --- | --- |
| Cliente | AUTO. Catálogo, imágenes, carrito, checkout demo, historial, seguimiento, perfil y límites de cantidad. EMULADOR. Se abrió y revisó el catálogo | [Catálogo demo](evidencias/android-cliente-catalogo.png) y `test/cliente_flow_test.dart`, `test/product_card_accessibility_test.dart`, `test/product_image_test.dart` |
| Vendedor | AUTO. Pedidos, aprobación, asignación, entregas, filtros y cuenta. EMULADOR. Se abrió el listado y se comprobó la jerarquía de datos | [Pedidos demo](evidencias/android-vendedor-pedidos.png) y `test/vendedor_flow_test.dart`, `test/role_interface_keyboard_test.dart` |
| Repartidor | AUTO. Entregas, historial, confirmación, incidencia y permisos de acciones con caché. EMULADOR. Se abrió el listado de entregas | [Entregas demo](evidencias/android-repartidor-entregas.png) y `test/repartidor_flow_test.dart`, `test/remote_delivery_dialog_test.dart` |
| Administrador | AUTO. Panel, usuarios, empleados, catálogo e inventario, teclado y estados. EMULADOR. Se abrió Ventas y se exportó el período seleccionado | [Ventas demo](evidencias/android-administrador-ventas.png) y `test/administrador_flow_test.dart`, `test/dashboard_widgets_test.dart` |
| Accesibilidad | AUTO. Cuatro roles, 320/360/390/430 px lógicos, escalas 1×/1,6×/2×, contraste seleccionado, destinos y foco del formulario | `test/ui_role_accessibility_test.dart`, `test/ui_form_accessibility_test.dart` y registro de las pruebas dirigidas |
| CSV | AUTO. Permisos, filtros, fechas, formatos, volumen y fallo de escritura. EMULADOR. Selector Android, exportación efectiva a Descargas y lectura posterior. Se verificaron seis filas, siete columnas, BOM, fechas de Bolivia e importes | [CSV ficticio generado](evidencias/pedidos-demo-android.csv) y `test/admin_orders_csv_test.dart` |
| Icono y splash | EMULADOR. Android 16, salida nativa del lanzador y arranque. Las dos capturas corresponden al primer APK completo de recursos, antes de recargar el caché Dart | [Icono adaptativo](evidencias/android-icono.png), [splash nativo](evidencias/android-splash.png) |

**FÍSICO.** El usuario reportó un arranque anterior en Android 14, modelo `22041216G`. Esa evidencia corresponde a un estado anterior de la aplicación. El emulador de esta entrega no acredita TalkBack, validación física ni el funcionamiento de Firebase en producción.

El emulador Android 16 usa 1080 × 2400 píxeles físicos y densidad 420 dpi, cerca de 411 px lógicos de ancho. La compilación final se instaló con Wi-Fi y datos móviles desactivados. La pantalla de acceso ofreció cuentas locales y los cuatro roles mostraron el aviso de demostración. El CSV ejercitó solo esa fuente.
