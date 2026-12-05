# Cierre final de PharmaLab — 05/12/2026

## Alcance definitivo

Auditoría de estabilidad y preparación local de entrega. No se amplía alcance,
no se modifica diseño y se conserva el trabajo integrado de los tres roles de
desarrollo. **Recuperación y cambio obligatorio de contraseñas de empleados:
pospuestos.** Los empleados nuevos utilizan directamente la contraseña asignada
por el administrador y `credencial_estado: normal`. La recuperación por correo
del cliente permanece independiente. Las restricciones de credenciales antiguas
se conservan; no se normalizan cuentas reales automáticamente.

## Inspección y cobertura

- Empleados: `EmployeeRepository` crea Auth mediante instancia secundaria y
  aprovisiona empleado, perfil y contador en transacción. Alta parcial se informa
  como pendiente, no como éxito. Edición/activación/desactivación mantienen
  `usuarios` y `empleado` coherentes; identificadores y vínculos se preservan.
- Inicio de sesión Firebase: perfiles activos, credencial normal y vínculo/cargo
  únicos para vendedor y repartidor. Administrador heredado conserva acceso.
  Backend comprueba actor y repartidor asignable, no solo la visibilidad de UI.
- Pedidos: cobertura de varios productos/lotes, FEFO y FIFO, vencimiento Bolivia,
  unidades comerciales/base, concurrencia, idempotencia, rollback, cancelación
  y restitución única. Entrega fallida conserva reserva; no descuenta de nuevo
  al aprobar/asignar/entregar.
- Farmacias: gestión, permisos por farmacia, deuda/regularización, auditoría y
  bloqueo de compra existentes. Catálogo e historial siguen accesibles con deuda.
- Regresión del trabajo integrado: suite Flutter completa, carrito/persistencia,
  perfil/cola offline, reconciliación, PDF, notificaciones y navegación de cuatro
  roles; backend incluye outbox FCM y aislamiento de dispositivos por cuenta.
  Tests locales no certifican recepción FCM real ni rendimiento físico.

## Corrección localizada durante esta auditoría

La primera ejecución de `Validate-Delivery.ps1 -Full` pasó analyze, 283 pruebas
Flutter y 195 pruebas Node, pero falló un caso callable con
`functions/internal` en lugar de `functions/unauthenticated`. El runner inicia
Auth y Firestore, no Functions. Su filtro negativo de inclusión también podía
coincidir con el nombre de archivo bajo Node 26 y ejecutar el caso excluido.
Se cambió a `--test-skip-pattern` explícito; no se alteró la lógica de pedidos ni
se debilitó ninguna regla. La prueba requiere Functions y queda fuera de este
alcance Render. El flujo HTTP real contra emuladores sí se ejecuta.

También se amplió la prueba existente de edición/desactivación de empleados
para comprobar reactivación coherente en ambos documentos, con variantes Spark
y Render. No se reimplementó gestión de empleados.

Archivos modificados en esta auditoría: `functions/scripts/validate-delivery.cjs`,
`functions/test/employees.rules.cjs`, `docs/colaboracion/PLAN_TRABAJO.md`,
`docs/colaboracion/PROGRESO.md` y los dos documentos de cierre/entrega.
Los cambios locales anteriores de Android, acceso de empleados y presentación
se conservaron. El arreglo Android de rutas D:/C: es antecedente de esta sesión,
no un nuevo cambio de arquitectura. No se modificaron reglas ni índices aquí.

## Evidencia vigente

`scripts/Validate-Delivery.ps1 -Full`: salida 0 en la repetición completa con
runner corregido. `flutter analyze`: sin observaciones.

| Fase de la ejecución final | Aprobadas | Fallidas | Omitidas reportadas |
| --- | ---: | ---: | ---: |
| Flutter completa | 283 | 0 | 0 |
| Unidades: acceso/credenciales/inventario/notificaciones | 21 | 0 | 0 |
| Integración Auth/credenciales y HTTP Render local | 19 | 0 | 0 |
| Reglas empleados Spark y checkout | 87 | 0 | 0 |
| Reglas empleados Render | 29 | 0 | 0 |
| Pedidos múltiples y regresión | 39 | 0 | 0 |
| Reglas inventario/farmacias/historial/logística | 40 | 0 | 0 |
| Reglas inventario/farmacias Render | 14 | 0 | 0 |
| **Total final** | **532** | **0** | **0** |

**Un caso adicional excluido por filtro**: callable autenticado, que requiere
Functions y no pertenece al flujo HTTP Render. Node no lo cuenta como `skipped`:
532 aprobadas, 0 fallidas y 1 excluida del universo previsto. No se suman los
reintentos previos al total. Las variantes de reglas son ejecuciones distintas
del mismo contrato, no 532 funcionalidades independientes. Primer intento:
478 aprobadas y 1 fallida; el fallo del runner se corrigió y la repetición pasó.

`npm.cmd --prefix functions audit --omit=dev`: salida 0, **0 vulnerabilidades**
(informativas, bajas, moderadas, altas y críticas: todas 0).

`scripts/Build-PharmaLab.ps1 -Demo`: salida 0, `assembleRelease` en 575,8 s.
APK generado y verificado:

- Ruta: `build/app/outputs/flutter-apk/app-release.apk`.
- Tamaño: 82.589.858 bytes (78,8 MiB).
- SHA-256: `E0BBBE910793ACD49BC1B585F3F3BD7E4CD84C47467D5B8611BFA6DE42BC1C3C`.
- `apksigner verify --print-certs`: salida 0, certificado `Android Debug`.
  Se reutilizó la clave debug existente; no se generaron claves privadas.
  Es un release de demostración, no una firma de distribución formal.
- Paquete `com.example.proyecto_final_movil`, versión `1.0.0` (1), minSdk 24,
  targetSdk 36; ABI arm64-v8a, armeabi-v7a y x86_64.
- Build con `PHARMALAB_DEPLOYMENT=render` y
  `PHARMALAB_API_URL=https://pharmlab-api.onrender.com`, sin habilitar Spark.
  La URL se verificó directamente dentro de `libapp.so` en las tres ABI del
  APK; no solo en el script. El build usa `lib/main.dart` y Firebase real.
- Advertencias de compatibilidad futura de Kotlin y APIs Java obsoletas no
  bloquearon la compilación; no se migraron dependencias durante el cierre.

**Datos y estabilidad: preparados localmente para entrega de demostración**, con
regresión automatizada aprobada y artefacto construido. Pendientes de aceptación:
prueba física final de este APK y correspondencia con backend/reglas remotos.
No se afirma que todos los flujos de los compañeros estén certificados en
producción; la suite integrada aprobó sin regresiones detectadas.

Logs locales regenerables, excluidos de Git:
`final-validation-test-output.log` (primer intento),
`final-validation-retry-test-output.log` (validación corregida),
`final-npm-audit-test-output.log` y `final-release-test-output.log`.

Entorno local: Flutter 3.47.7, Dart 3.13.5 y Node 26.9.0; backend declara Node 22
para Render. No se certifica una nueva ejecución con Node 22 ni el servidor
remoto por estas pruebas. No se actualizaron dependencias para la entrega.

## Antecedentes de producción y límites

El usuario ya confirmó en teléfono/Firebase real: correlativos de catálogo y
farmacias, lotes, edición/unidad oficial, historial e índice, gestión comercial,
deuda/regularización y parte de offline/PDF. Se conserva esta evidencia histórica;
no se atribuye a una prueba física nueva de este APK.

No se hicieron commit, push, despliegues Render/Firebase ni modificaciones de
datos reales. Reglas e índice locales se conservan para reproducibilidad.
El estado remoto debe compararse y cualquier publicación debe autorizarse.
La preparación local no sustituye la prueba física final ni una firma formal.

Pasos de Firebase, Render, GitHub, instalación y pruebas imprescindibles:
[PASOS_MANUALES_ENTREGA.txt](PASOS_MANUALES_ENTREGA.txt).
