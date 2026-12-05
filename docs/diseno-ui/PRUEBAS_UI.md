# Pruebas de entrega de Diseño UI

Ejecución del 05/12/2026 en Windows, Flutter 3.50.0 y Dart 3.14.0. Rama `feature/diseno-ui`, base `92e8306`, con cambios locales. Los escenarios de negocio ejecutados usaron demo o repositorios simulados.

| Comprobación | Aprobadas | Fallidas | Omitidas | Resultado y evidencia |
| --- | --- | --- | --- | --- |
| Línea base local recuperada | 250 | 0 | 0 | `.dart_tool/ui-baseline-tests.log` |
| Pruebas dirigidas finales, 20 archivos | 141 | 0 | 0 | `.dart_tool/ui-final-directed-serial.log` |
| Regresión Flutter completa | 313 | 0 | 0 | `.dart_tool/ui-final-suite-serial.log` |
| `flutter analyze --no-pub --no-fatal-infos` | — | — | — | Código de salida cero. 0 errores, 0 advertencias y 110 avisos informativos de deprecación de Material y localizaciones. 103 ya figuraban en la línea base local. `.dart_tool/ui-delivery-analysis.log` |
| `dart format` y `git diff --check` | — | — | — | Formato revisado en los Dart modificados, diff sin problemas de espacios |
| AAPT2 | — | — | — | Compilación y enlace local de recursos nativos Android |
| APK debug demo | — | — | — | Compilación x86_64 y arranque en el Android 16 del emulador. `.dart_tool/ui-android-verified-package.log` y [evidencias](EVIDENCIAS.md) |

La matriz automática de navegación contiene 48 casos. Cada rol se prueba a 320, 360, 390 y 430 px lógicos, con texto a 1×, 1,6× y 2×. Se verifica que los destinos responden, mantienen el índice seleccionado y tienen objetivo táctil. El catálogo tiene cobertura adicional de contenido, estados y acciones a esos mismos tamaños.

## Incidencias resueltas durante la verificación

- Historial del cliente a 320 px con 1,6× y a 390 px con 2×. El pie de la tarjeta usa líneas adicionales para evitar empujar el importe fuera de la pantalla.
- Panel administrativo a 320 px con 2×. Los títulos de sección y sus acciones pueden pasar a la línea siguiente.
- Las referencias de entrega preservan el número del pedido como texto independiente. Las pruebas de cliente y vendedor se desplazan hasta el contenido de listas perezosas y prueban acciones sobre elementos pulsables.
- El primer intento Android detectó AGP 9.1.0 frente al mínimo 9.1.1 que exige el SDK instalado. Se usó la bandera local de omisión de esa comprobación para el APK demo. El volumen C se llenó durante otro intento. Se preservaron y trasladaron los artefactos de compilación a D. Tras detectar un APK que montaba el splash pero carecía del kernel Dart, se apartó la salida incremental, se regeneró el paquete y se comprobaron `kernel_blob.bin` e `isolate_snapshot_data`.
- Una ejecución dirigida quedó sin espacio en los temporales del compilador. Las ejecuciones finales usaron dos trabajadores y terminaron. Los fallos intermedios están registrados por separado de la validación final.

## Comandos de reproducción

```powershell
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub --concurrency=2
flutter build apk --debug --no-pub --android-skip-build-dependency-validation --target-platform android-x64 -t lib/main_demo.dart
git diff --check
git status --short --branch
```

La arquitectura x86_64 corresponde al emulador. El APK verificado tiene SHA-256 `DAAA0119EE574104462E7C9EFAE1C53467104D2F814587FD4B637F99062EE3F9`. La entrega conserva las versiones del proyecto. La prueba iOS, TalkBack y la validación con teléfono físico se mantienen pendientes.
