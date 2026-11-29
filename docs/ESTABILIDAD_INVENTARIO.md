# Estabilidad funcional: productos, categorías, lotes e inventario

Fecha: 29/11/2026. Cambios locales; no se publicaron reglas, no se desplegó Render y no se consultaron ni modificaron datos reales en esta fase.

## Implementado

- Alta de productos con ID interno PROD###, separado de `codigo`. El documento `configuracion/contadores_productos` mantiene exactamente `ultimo_id` string y `ultimo_numero` entero. Producto, lote inicial, movimiento y contadores se escriben en una sola transacción. Stock cero no crea un lote vacío.
- Identificadores CAT### y LOTE###. La nomenclatura LOTE se comprobó en los archivos de auditoría y semillas existentes del repositorio; no se hizo una nueva lectura de producción. Se comprueba la inexistencia del documento destino antes de escribir. Una colisión o contador ausente/inconsistente cancela la operación y muestra un error. Los contadores nunca se reducen desde la aplicación.
- Entradas de mercadería atómicas con lote, contador y movimiento, validando existencia/actividad del producto y vencimiento futuro cuando corresponde. Ya no hay dos escrituras independientes ni una modificación optimista de stock local antes de confirmar Firebase.
- Pantalla **Inventario → Administrar catálogo**: edición de nombre, código, marca, descripción, presentación, concentración, material, talla, unidad de venta, unidades por envase, precio, categoría, control de vencimiento y estado. No permite modificar ID ni cargar imágenes. Conserva los campos adicionales existentes mediante actualizaciones parciales.
- Búsqueda por nombre, código, categoría e identificador; filtros por activo/inactivo. Los filtros de agotados, stock bajo y vencimiento siguen en Inventario.
- Administración de categorías: alta, edición, activación y desactivación. Compara nombres normalizados (mayúsculas, espacios y tildes) contra todas las categorías, incluidas las inactivas. Las operaciones se serializan usando el contador y su revisión; se rechazan operaciones basadas en una lectura desactualizada.
- La desactivación exige desactivar o reasignar previamente los productos activos: esa es la resolución explícita disponible. La revisión del documento de categoría protege la comprobación ante altas/reactivaciones simultáneas desde esta aplicación.
- Las categorías activas se consultan en los formularios y se reciben por snapshots en el catálogo del cliente. Los documentos antiguos sin `estado` se consideran categorías activas.
- Ajustes por lote con cantidad positiva o negativa y motivo obligatorio. La transacción vuelve a leer el saldo, impide negativos y registra antes/después. No modifica pedidos, detalles ni asignaciones; los pedidos confirmados ya descontaron su stock disponible.
- Diálogos desplazables, validación, cancelación y confirmación, liberación de controladores después de terminar la transición, indicador de guardado, errores y ausencia de resultados. Usa el tema global existente. La verificación visual en un teléfono físico queda como prueba manual pendiente.

## Funciones que ya existían y se conservaron

Alta de productos con campos comerciales, cambio de precios, entrada de mercadería, carga de categorías, panel de existencias por producto/lote, agotados, stock bajo, vencidos y próximos a vencer. El catálogo ya recibe cambios de Firestore en tiempo real. Se conservan FEFO, exclusión de vencidos, presentaciones y factores comerciales, pedidos transaccionales e idempotencia.

Nombre, presentación, unidad de venta, precio finito positivo y unidades por envase positivas son obligatorios. Concentración, material y talla permanecen opcionales: los documentos de categorías actuales no definen un esquema obligatorio por tipo. El vencimiento es obligatorio para lotes de productos marcados `requiere_vencimiento`. No se inventaron requisitos clínicos a partir del nombre de una categoría.

## Modelo de datos

Se mantienen `productos`, `categorias` y `lotes_productos`, sin migrar ni renumerar documentos existentes. Los IDs aleatorios previos y sus referencias siguen siendo válidos para edición.

Campos adicionales:

- `productos.lote_inicial_id`: ID del lote inicial o null cuando el stock inicial es cero.
- `categorias.estado`: booleano; ausente equivale a activo. `revision_inventario`: entero monotónico usado para detectar cambios durante una desactivación. Se incrementa al crear/editar productos en esa categoría y al editarla.
- `configuracion/contadores_categorias.revision`: entero monotónico para serializar altas y cambios de nombre. Se inicializa automáticamente a 1 en la primera operación; opcionalmente se puede crear con 0. Productos y lotes mantienen sus contadores de dos campos.
- `lotes_productos.fecha_ingreso`: timestamp del servidor. `ultimo_movimiento_id`: referencia al último movimiento administrativo. No sustituye `ultimo_pedido_id` ni las asignaciones del backend.
- Nueva colección `movimientos_inventario`: documentos de auditoría con ID automático y campos `lote_id`, `producto_id`, `cantidad` (entero con signo), `antes`, `despues`, `motivo`, `usuario_id`, `fecha` (timestamp del servidor). Se crean junto al cambio del lote; son inmutables desde clientes. La colección raíz complementa, sin reemplazar, los movimientos históricos que el backend registra bajo pedidos.

El stock vendible sigue calculándose desde los lotes. `productos.stock` es un campo heredado y conserva el valor inicial en altas nuevas; no debe usarse como saldo operativo ni para reponer manualmente stock. Los ajustes son en unidades de inventario del lote; no se multiplica por el contenido por envase.

## Contadores: configuración manual en Firebase

No ejecutar la aplicación nueva contra producción hasta revisar estos valores y publicar las reglas correspondientes con autorización.

1. Conserva `configuracion/contadores_productos` con `{ ultimo_id: "PROD010", ultimo_numero: 10 }` **solo si 10 es el mayor número ya utilizado históricamente**. La primera alta será PROD011. Si PROD011 existe, la app cancela todo; no lo sobrescribe.
2. Revisa todos los IDs de `categorias` que coincidan con `^CAT[0-9]+$`, sus referencias en productos, copias de seguridad y registros de eliminaciones. Obtén el mayor sufijo numérico histórico N. Crea `configuracion/contadores_categorias` con `ultimo_numero: N` (entero), `ultimo_id: "CAT" + N con mínimo tres dígitos`; `revision: 0` es opcional.
3. Haz lo mismo con `lotes_productos`, referencias en detalles/asignaciones/movimientos y respaldos, usando `^LOTE[0-9]+$`. Crea `configuracion/contadores_lotes` con `ultimo_numero: M` (entero) y `ultimo_id: "LOTE" + M con mínimo tres dígitos`.
4. Si una colección nunca tuvo IDs de esa familia, y el historial confirma que nunca se emitieron, usa 0 / CAT000 o 0 / LOTE000. No uses esos valores solo porque la colección esté vacía. Si faltan antecedentes de IDs eliminados, no es posible inferir el máximo histórico solo con los documentos actuales: recupera respaldos antes de fijar el contador.
5. Nunca disminuyas un contador para llenar huecos o reutilizar IDs. No renombres documentos aleatorios existentes. El código comercial del lote sigue en `codigo_lote`; se conserva la lectura de `numero_lote` en históricos.

Los máximos reales de categorías y lotes **no se presuponen**. Tampoco se ajustó ningún contador remoto.

## Reglas preparadas para publicar

Ambos archivos (`firestore.rules` y `firestore.render.rules`) exigen un administrador activo para mantenimiento. Se prohíbe borrar físicamente productos, categorías y lotes, incluso sin referencias: es una protección conservadora para todos los históricos. Altas y contadores deben ir vinculados; los ajustes exigen saldo no negativo y movimiento inmutable consistente. Spark conserva su débito de lotes por pedidos; Render conserva el bloqueo del bypass de pedidos desde clientes.

Las reglas no pueden consultar arbitrariamente todos los productos para decidir una desactivación ni garantizar por sí solas la unicidad global de nombres: esas comprobaciones transaccionales están en el servicio administrativo. No se debe escribir manualmente categorías sin aplicar esas comprobaciones.

Después de revisión y autorización, publicar **una** variante según el modo utilizado, desde la raíz:

```powershell
# Backend Render (configuración habitual indicada por la documentación existente):
firebase deploy --only firestore:rules --config firebase.render.json --project proyecto-pharmalab
# Alternativa Spark directo (no publicar encima de Render por error):
firebase deploy --only firestore:rules --config firebase.json --project proyecto-pharmalab
```

Estos comandos son instrucciones; no se ejecutaron. No hace falta desplegar Render por las funciones administrativas. El único cambio del servidor Node permite puertos locales alternativos en modo de pruebas; la validación de producción se conserva.

## Verificación automatizada

Resultados finales:

- `flutter analyze`: sin problemas en la ejecución final.
- Flutter: 220 pruebas de la suite completa aprobadas y 1 prueba adicional aprobada de la pantalla nueva en 360 × 740, con teclado, cancelación y reapertura. Total comprobado: 221.
- Seguridad y backend: 167 pruebas aprobadas en la ejecución principal (Spark, seguimiento Render, FEFO, idempotencia, HTTP y callable); 32 adicionales aprobadas con `firestore.render.rules` para inventario y empleados. Total: 199; cero fallos y cero omitidas. Proceso final con código 0.
- `git diff --check`: sin errores de espacios.
- No se realizó la prueba física en teléfono ni se validaron los contadores reales; los pasos manuales están detallados abajo.

Evidencias locales (logs ignorados por Git): `stability-flutter-verified.log`, `stability-maintenance-widget-verified.log`, `stability-final-regression.log` y `stability-analyze-result.log`. Las ejecuciones preliminares detectaron restricciones de permisos, diferencias de puertos/proyecto demo y dependencias de npm/Functions del entorno de pruebas; se corrigieron antes de la ejecución final. El equipo usa Node 26 aunque `package.json` declara Node 22; las pruebas se completaron con ese runtime.

Reproducción desde la raíz (PowerShell):

```powershell
flutter analyze
flutter test
npm.cmd --prefix functions ci --ignore-scripts --no-audit --no-fund
firebase.cmd emulators:exec --only firestore,auth,functions --project demo-pharmalab --config firebase.admin-stability.json "node functions/scripts/test-admin-stability.cjs"
```

La configuración de prueba usa exclusivamente Firestore 127.0.0.1:8085 y Authentication 127.0.0.1:9098 y Functions 127.0.0.1:5002. Las pruebas aceptan también los puertos anteriores 8080/9099. Las pruebas de reglas usan proyectos demo separados y datos ficticios. Algunas pruebas negativas producen PERMISSION_DENIED: es el resultado esperado; se debe revisar el resumen de aprobadas/fallidas.

## Verificación exacta desde el teléfono

Estas operaciones escriben datos: realizar primero en emuladores o en un entorno de prueba. Para ejecutarlas sobre Firebase real, el propietario debe autorizar y configurar contadores/reglas previamente. No se han ejecutado desde este equipo sobre producción.

1. Instala/ejecuta la compilación actualizada con el mismo método del proyecto. Para producción con Render conserva el valor habitual de `PHARMALAB_API_URL`: `flutter run --dart-define=PHARMALAB_API_URL=<URL habitual de Render>`. No inventar una URL ni cambiar de modo de pedidos durante la prueba.
2. Inicia sesión con un administrador activo. Abre Inventario y el icono **Administrar catálogo** de la barra superior.
3. En Categorías registra un nombre nuevo. Intenta repetirlo variando mayúsculas/espacios/tildes: debe mostrar duplicado. Edita descripción y vuelve a abrir para comprobar persistencia.
4. Regresa a Inventario y toca **Nuevo producto**. Selecciona la categoría recién creada, código comercial distinto del ID, presentación, unidad, unidades por envase y precio. Usa stock inicial mayor que cero y vencimiento futuro si lo requiere. Confirma una sola vez.
5. En consola, comprueba que el ID es PROD011 si el contador partía de 10; su código comercial debe conservar el valor escrito. Comprueba el lote LOTE siguiente, el movimiento y ambos contadores. Un fallo de permisos/contador debe dejar todo sin crear. Para probar una colisión de contador, hacerlo únicamente en emuladores.
6. En Administrar catálogo → Productos busca por nombre, código y categoría. Edita precio y datos opcionales. Desactiva el producto y comprueba que desaparece del catálogo del cliente; vuelve a activarlo y verifica los cambios. La sesión de un vendedor, cliente o administrador inactivo no debe poder escribir.
7. Intenta desactivar su categoría mientras el producto siga activo: debe pedir desactivar/reasignar primero. Desactiva el producto y luego su categoría; no debe aparecer al crear productos ni en categorías del cliente. Reactiva la categoría antes de reactivar el producto.
8. En Inventario registra una entrada para un producto existente. Verifica nuevo ID LOTE, código comercial, vencimiento y aumento del saldo utilizable. Un lote vencido no se ofrece como stock vendible. No multiplicar por unidades por envase.
9. En Administrar catálogo → Lotes abre un ajuste: suma 2 con motivo; resta 1 con motivo. Confirma los movimientos antes/después. Intenta restar más del saldo: debe rechazarse sin crear movimiento. Motivo vacío y cantidad cero deben impedir confirmar.
10. Comprueba filtros de Inventario: agotados, bajo stock, vencidos y por vencer; revisa los saldos por lote. Los datos de vencidos se preparan únicamente en emuladores, porque la aplicación rechaza nuevas entradas ya vencidas.
11. Confirma un pedido de prueba, anota las asignaciones y ajusta solo el saldo restante del lote. Verifica que no cambian los detalles/asignaciones del pedido y que una resta excesiva se rechaza. La cancelación posterior sigue la lógica existente del backend.
12. Repite con pantalla pequeña y teclado abierto: desplaza los formularios, cancela con botón y Atrás, vuelve a abrir y confirma. Comprueba estados de conexión/error, búsqueda sin resultados y actualización del catálogo en otra sesión.

## Archivos modificados

- `lib/services/pharma/catalog.dart`, `lib/services/pharma_service.dart`: transacciones, mantenimiento, validaciones y auditoría.
- `lib/domain/inventory_policy.dart`: formato de IDs y normalización de nombres.
- `lib/screens/administrador/admin_inventory_screen.dart`: acceso a mantenimiento.
- `lib/screens/administrador/admin_catalog_maintenance_screen.dart`: gestión de productos/categorías y ajustes por lote.
- `lib/data/repositories/catalog_repository.dart`: exclusión de categorías desactivadas en snapshots.
- `firestore.rules`, `firestore.render.rules`: seguridad de inventario y contadores.
- `test/inventory_policy_test.dart`, `test/admin_catalog_maintenance_test.dart`, `functions/test/admin_inventory.rules.cjs`: pruebas nuevas.
- `functions/test/logistics.rules.cjs`: contrato actualizado: alta con contador y borrado prohibido.
- `functions/test/http.test.js`, `functions/test/orders.test.js`, `functions/seed-emulator.js`, `functions/src/server.js`, `functions/src/index.js`: soporte de puertos locales alternativos para aislar las pruebas; sin cambios a la lógica de pedidos ni a la configuración de producción.
- `firebase.admin-stability.json`, `functions/scripts/test-admin-stability.cjs`: ejecución reproducible de pruebas aisladas y ambas variantes de reglas.
- Este documento. `docs/ADMIN_FORMULARIOS.md` describe la implementación anterior con batch; queda sustituida en ese punto por la transacción descrita aquí.

No se modificó la gestión de farmacias, recuperación de contraseñas, notificaciones, exportaciones ni sincronización offline. No se añadió almacenamiento ni subida de imágenes.
