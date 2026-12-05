# Verificación de PharmaLab en Android

Usar un dispositivo de pruebas o un emulador aislado. Arrancar `lib/main_demo.dart` y seleccionar las cuentas demo desde la pantalla de acceso. Con ese punto de entrada, las altas, compras y operaciones del guion usan datos ficticios. El punto de entrada `lib/main.dart` usa Firebase real.

```powershell
flutter devices
flutter run --no-pub -d <ID_ANDROID> -t lib/main_demo.dart
```

| Verificación | Secuencia y resultado esperado |
| --- | --- |
| Cliente | Entra a Productos destacados, abre Explorar catálogo, cambia categoría y busca un producto. Comprueba títulos largos, fotos y el marcador Sin foto. Añade una unidad y usa Ver carrito. En el carrito prueba teclado, mínimo y tope de stock. Completa un pedido demo y revisa historial, seguimiento y Mi cuenta |
| Vendedor | Alterna Pedidos, Entregas y Mi cuenta. Filtra pedidos por estado, abre el detalle y verifica fechas, cantidades, importe histórico y acciones según el estado. Usa una cuenta demo si vas a aprobar o asignar |
| Repartidor | Abre Mis entregas e Historial. Comprueba dirección, fechas y los campos ausentes. Abre el detalle, inicia una entrega ficticia y vuelve a verificar «En ruta». Abre y cancela el formulario de incidencia con teclado visible |
| Administrador | Cambia el período en Panel, visita Ventas e Inventario, luego Usuarios y Operaciones. Revisa indicadores, estados de carga y vacíos. Comprueba que Nuevo usuario no cubre filas y que los botones de los formularios se alcanzan con teclado visible |
| CSV demo | En Panel → Ventas elige un período con pedidos demo. Pulsa Exportar pedidos demo (CSV), guarda en Descargas y abre el archivo. Comprueba encabezados, BOB, fechas y delimitador. Repite cancelando el selector y con un período sin datos |
| Icono y splash | Busca PharmaLab en el lanzador, verifica la silueta y los degradados. Fuerza la detención de la app demo y abre de nuevo desde el icono. Observa el splash antes del acceso. Repite en modo oscuro del sistema y con otra máscara del lanzador si está disponible |
| Accesibilidad | Repite a 320, 360, 390 y 430 px lógicos y con texto normal, 1,6× y 2× según permita el equipo. Con TalkBack, recorre primero los encabezados y luego botones, campos y estados seleccionados. Confirma que las acciones se anuncian con su función y que el contenido completo se alcanza con desplazamiento |

Registrar por prueba el modelo, Android, ancho, escala, punto de entrada, SHA y resultado. Adjuntar solo capturas de fixtures sin credenciales. Distinguir prueba en emulador de prueba física.

El APK verificado se compiló para el emulador x86_64. En teléfono compilar para el dispositivo con `flutter run`. El SDK Flutter instalado exigió AGP 9.1.1 y el proyecto conserva 9.1.0. En la validación local se usó `--android-skip-build-dependency-validation` únicamente para compilar el APK debug de prueba. El integrador debe resolver las versiones para una compilación de entrega sin ese parámetro.
