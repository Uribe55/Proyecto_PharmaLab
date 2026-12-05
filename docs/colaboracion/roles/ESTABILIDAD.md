# Integrante 1: estabilidad

Rama `feature/estabilidad`, desde el SHA común. Leer [plan](../PLAN_TRABAJO.md) y [progreso](../PROGRESO.md).

## Ya cerrado

No reimplementar altas correlativas de productos/categorías, alta de lotes, edición de productos, limpieza de unidad ni historial cliente: verificados por el usuario en producción. Reglas actualizadas publicadas e índice compuesto creado manualmente y comprobado. Conservar código y archivo local del índice; no publicar de nuevo como requisito de esta rama.

## Pendientes

1. Bloque 2 de farmacias/cuenta implementado y probado automáticamente: revisar `../PROGRESO.md` y `../../BLOQUE_2_FARMACIAS_GUIA.txt`. Pendiente publicación autorizada de las nuevas reglas y validación física, sin repetir la implementación.
2. Resolver brechas de recuperación de contraseñas de empleados con el modelo real de acceso; no exponer contraseñas ni asumir que correos institucionales ficticios reciben mensajes.
3. Validar pedidos múltiples, cancelación/restitución única, FEFO e integración logística existente en emuladores; registrar pendientes de teléfono por separado.
4. Revisar permisos y preparar APK release firmado tras integración; mantener claves fuera del repositorio.

Responsabilidad principal: dominios comerciales, servicio Pharma, empleados, repositorios de datos, reglas y backend. Coordinación previa con integrante 2 para reintentos/offline e integrante 3 para pantallas compartidas/CSV. No cambiar dependencias o main sin el integrador. No desplegar ni modificar datos reales por esta asignación.

Aceptar cada tarea con regresiones apropiadas, evidencia AUTO y validación física solo si está autorizada. Actualizar únicamente filas propias de PROGRESO e informar el contrato de cualquier cambio de datos o API.
