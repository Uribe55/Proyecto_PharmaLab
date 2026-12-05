# Cierre de estabilidad — candidato para entrega (05/12/2026)

Base: ZIP local PharmaLab_Fuente_Final_20261205_044127.zip, rama main, HEAD declarado 23d783f97ef0a996629d0836e5e1566b7ef68d45. El ZIP incluye modificaciones no necesariamente publicadas. No sustituir el trabajo de otros integrantes ni restaurar una copia remota antigua. Las rutas consultadas de GitHub aún mostraban el alcance anterior de credenciales; no se pudo verificar el SHA remoto completo.

## Alcance y decisiones

- Empleados: conservar alta con `credencial_estado: normal`, contraseña asignada en Firebase Authentication, edición y actividad pareadas, contador EMP y correo institucional. La recuperación y el cambio obligatorio quedan fuera del alcance. Las rutas HTTP retiradas permanecen retiradas; se conserva el módulo histórico interno y el bloqueo de cuentas con operaciones inciertas. La recuperación por correo de farmacias permanece.
- Corregido: el login remoto de vendedores y repartidores requiere un vínculo EMP único, activo y con cargo coherente. Se admite un perfil heredado sin `empleado_id` solo si tiene un único empleado válido; no se cambia el administrador heredado sin EMP.
- Corregido: Render rechaza la asignación de nuevas entregas a repartidores restringidos, inactivos o con vínculo incoherente/duplicado; las operaciones de vendedores y repartidores también verifican el vínculo. No se reasignan entregas anteriores ni se relajan permisos. Los candidatos no necesitan un token propio para ser asignados.
- Corregido: el lanzador Real y el script de APK fijan explícitamente `PHARMALAB_DEPLOYMENT=render` y la URL existente.
- Preparado: firma propia con `android/key.properties` local; ningún secreto en Git. Modo de demostración permite APK release con firma debug explícitamente. No se ha compilado ni firmado un APK aquí.
- Se conservan sin reescritura inventario, productos, categorías, lotes, FEFO/FIFO, pedidos, cancelación, auditorías, farmacias, reglas integradas y único índice compuesto. Se mantienen las funcionalidades SQLite/offline/FCM/PDF/CSV/UI de otros integrantes. No se cambian dependencias ni `package-lock.json`.
- No hay migración automática de datos, publicación, commit/push remoto, ni cambio de permisos IAM. Cuentas antiguas en temporal/error/intermedios permanecen restringidas. Desactivar EMP006 de prueba y crear una nueva cuenta ficticia por la interfaz cuando se publique la versión integrada. No editar credencial_estado manualmente.

## Validación

- Ejecutado en Node 22.16.0: 4 pruebas unitarias nuevas de vínculo/asignación y 6 históricas de credenciales (10/10). Estas últimas solo prueban un módulo interno; no representan endpoints habilitados.
- Sintaxis Node verificada en archivos modificados. Revisión estática de contratos y del índice. La prueba HTTP nueva se incluye para ejecución local, no se ejecutó aquí.
- No se pudo completar npm ci en este entorno; no hay SDK Flutter/Dart, PowerShell ni Firebase Emulator Suite aquí. Por tanto, no se certifica flutter analyze/test, build release, reglas compiladas ni integración en emuladores para esta revisión. Los resultados anteriores de 279 pruebas Flutter y otras suites son antecedentes, no resultados de este candidato.
- Las reglas mostraron anteriormente avisos de 1000 expresiones en casos negativos. No se reestructura su autorización a última hora; comprobar las operaciones positivas en emulador y teléfono. Revisar antes de uso operativo definitivo.
- `scripts/Validate-Delivery.ps1` valida Flutter, las reglas en ambos modos, HTTP, integración de rutas retiradas, pedidos Spark, inventario, farmacias, seguimiento y logística con emuladores demo, sin credenciales reales. `-Full` añade la suite comercial orders.test.js omitiendo solamente el callable autenticado que exige Functions Emulator. `-InstallDependencies` fuerza npm ci (por defecto se reutilizan dependencias presentes). Auditar dependencias de producción aparte. Las pruebas se detienen al primer fallo.

## Criterio de aceptación

Desarrollo candidato preparado; no declarar producción verificada hasta pasar las validaciones, sincronizar Render y reglas del mismo SHA, probar los cuatro roles y generar/instalar el APK release. Ver guía externa incluida en el paquete.
