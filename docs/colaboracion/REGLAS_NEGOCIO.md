# Reglas de negocio que deben preservarse

- Administrador gestiona catálogo, inventario y empleados; vendedor opera pedidos; repartidor solo realiza operaciones logísticas autorizadas; cliente consulta y compra para su farmacia. Las políticas de UI no sustituyen reglas ni validación del backend.
- Cliente activo y farmacia activa vinculada por `usuario_id`; filtrar historial por `id_cliente`. No resolver permisos ampliando listados ni usando UID como código FARM.
- Producto/categoría correlativos con transacción y contador; registro de lote y movimiento coherentes. Categoría inactiva no debe recibir productos activos; no eliminar físicamente dependencias para corregir un formulario.
- Guardar únicamente `unidad_medida`; leer el alias legado y eliminarlo al editar, dentro de la actualización atómica. No confundir unidad de venta con contenido por envase.
- FEFO: lote válido con vencimiento más próximo primero para perecederos. FIFO y desempate determinista cuando corresponde. Excluir lotes vencidos, con fecha inválida, inactivos, bloqueados o no comercializables conforme a las políticas existentes.
- No descontar por segunda vez al aprobar, despachar o entregar. Mantener factores para inventario base y presentaciones comerciales; no multiplicar stock antiguo por `unidad_por_envase`.
- Confirmación múltiple calcula precios y cantidades en servidor, asigna lotes y escribe atómicamente pedido/detalles/operación/stock. Leer antes de escribir; reintentos con la misma clave retornan el resultado sin duplicar pedido ni descuento.
- Cancelación conserva política por estado y actor, registra historial y restituye una sola vez las cantidades de los lotes asignados. No hacer devoluciones desde UI sin pasar por el contrato existente.
- Conservar importes/nombres/presentaciones históricos de pedido. Datos actuales pueden enriquecer una vista, no recalcular ventas pasadas.
- Mantener referencias internas y numeración comercial separadas. No bajar contadores, reutilizar códigos ni renombrar documentos históricos.
- Caché es respaldo de lectura, no confirmación de una compra. Distinguir datos pendientes/en caché de recepción del servidor; no ocultar errores de permisos o índice como simples desconexiones.

Referencias: `lib/domain/`, `functions/src/{orders,inventory,order_actions}.js`, `../PEDIDOS_MULTIPLES_TRANSACCIONALES.md`, `../NUMERACION_COMERCIAL.md`, `../ESTABILIDAD_INVENTARIO.md`. La política demo puede tener diferencias respecto del contrato remoto; verificar el adaptador concreto antes de extenderla.
