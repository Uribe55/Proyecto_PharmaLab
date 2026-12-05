# Modelo de datos y compatibilidad

Resumen de rutas existentes, no esquema exhaustivo. Revisar reglas y mappers antes de cambiar campos.

| Ruta | Claves/contrato relevantes |
| --- | --- |
| `usuarios/{uid}` | Perfil Auth: `rol`, `estado`; UID independiente de códigos comerciales |
| `farmacia_cliente/{FARM###}` | `usuario_id`, `estado`, `nombre_farmacia`; propiedad del cliente |
| `nits_farmacia/{nit}` | Reserva de unicidad: `farmacia_id`, `usuario_id` |
| `empleado/{EMP###}` | `usuario_id`, cargo y datos laborales; colección singular |
| `categorias/{CAT###}` | `nombre`, `descripcion`, `estado`, `revision_inventario` |
| `productos/{PROD###}` | `nombre`, `precio`, `presentacion`, `categoria_id`, `estado`, `unidad_medida`, `unidad_por_envase`, `requiere_vencimiento` |
| `lotes_productos/{LOTE###}` | `producto_id`, `cantidad_disponible`, `codigo_lote`, `fecha_ingreso`, `fecha_vencimiento`, `estado`, `ultimo_movimiento_id` |
| `movimientos_inventario/{id}` | Auditoría administrativa: `lote_id`, `producto_id`, cantidad antes/después, actor, fecha, motivo |
| `direcciones/{id}` | `id_cliente`, `nombre`, `direccion`, `referencia`, `estado`, número comercial cuando corresponde |
| `pedidos/{id}` | `id_cliente`, `schema_version`, `numero_comercial`, `estado`, `fecha_pedido`, importes y snapshots de líneas |
| `pedidos/{id}/detalle_pedido/{detalle}` | Líneas históricas; `DET001`, `LINEA1` y formatos anteriores compatibles |
| `pedidos/{id}/historial_estado/{evento}` | Transiciones, actor y fecha; aliases históricos en mapper |
| `pedidos/{id}/asignaciones_lotes/{id}` | Distribución de cantidades entre lotes del contrato múltiple |
| `pedidos/{id}/movimientos_inventario/{id}` | Movimientos vinculados al pedido; no confundir con auditoría administrativa raíz |
| `usuarios/{uid}/operaciones_pedido/{id}` | Resultado/clave de idempotencia de operaciones |
| `farmacia_cliente/{id}/historial_comercial/{evento}` | Bloque 2: auditoría administrativa inmutable con motivo, `fecha` del servidor, `administrador_uid`, usuario, flags anteriores de ambos documentos y flags nuevos |
| `entregas/{id}`, `entregas/{id}/detalle_entrega/{id}` | Asignación y estado logístico, líneas de entrega según esquema |
| `configuracion/contadores_*` | Contadores de farmacia, empleados, productos, categorías, lotes, pedidos y direcciones |

## Identificadores

`FARM`, `EMP`, `PROD`, `CAT`, `LOTE`, `PED` y `DIR` usan al menos tres dígitos, sin truncar valores mayores. Inventario asigna IDs correlativos en transacción; pedidos/direcciones nuevos pueden separar ID interno aleatorio de `numero_comercial`. Hay documentos históricos con ID legible. No renombrar ni inferir referencias a partir del número mostrado.

Los contadores no tienen todos el mismo esquema: inventario usa `ultimo_numero`/`ultimo_id`; pedidos/direcciones incluyen `ultimo_documento_id`; categorías también usan revisión. Conservar validación estricta e incremento atómico, no convertir cadenas/doubles silenciosamente ni reiniciar contadores.

## Campos heredados

Bloque 2: `estado` y `tiene_deuda_vencida` conservan sus nombres en usuario/farmacia. Ante documentos antiguos incoherentes, la lectura administrativa combina actividad con AND y deuda con OR; el siguiente guardado autorizado sincroniza ambos y registra los dos antecedentes. No hay migración masiva. El usuario incluye únicamente el puntero `ultimo_cambio_comercial: {farmacia_id, evento_id}` para que las reglas puedan comprobar la escritura pareada y la auditoría sin buscar una farmacia por consulta. NIT y vínculo permanecen inmutables desde este formulario. Estas reglas nuevas aún no fueron publicadas en este bloque.

- Producto: `unidad_medida` es oficial; `unidadMedida` solo fallback de lectura. Si ambas contienen texto, prima la oficial. `FirestoreProductFields` centraliza lectura/limpieza al editar.
- Pedido: conviven `linea` y `lineas`, esquemas `spark_single_v2`, `transactional_multi_v1` y antecedentes. No migrar ni normalizar datos reales desde tareas de desarrollo.
- Historial: `fecha`/`fecha_cambio`, `estado`/`estado_nuevo`; conservar ausencia de evidencia, no inventar fechas.
- Entrega: el lector acepta `id_pedido`, `pedido_id` y otros aliases documentados en `FirestoreOrderReader.deliveryOrderId`.
- `stock` del producto y cantidades de lotes no deben asumirse equivalentes en todos los esquemas. Las existencias y factores se resuelven por las políticas actuales.

## Índice reproducible

`firestore.indexes.json` está versionado: colección `pedidos`, alcance `COLLECTION`, `id_cliente ASCENDING`, `fecha_pedido DESCENDING`. `firebase.json`, `firebase.render.json` y `firebase.emulator.json` lo referencian. El usuario confirmó creación manual y funcionamiento real el 04/12/2026. Conservar el archivo aunque el índice ya exista remotamente; no recrearlo ni desplegarlo en esta preparación.
