# Integrante 3: diseño e interfaz

Rama `feature/diseno-ui`, desde el SHA común. Leer [plan](../PLAN_TRABAJO.md) y [progreso](../PROGRESO.md).

## Pendientes

1. Retirar el banner técnico en producción mediante un cambio localizado y acordado en main; conservar selección de entorno y diagnóstico útil para desarrollo.
2. Integrar fotos y banner comercial en assets existentes; revisar permisos/licencias y fallbacks de imagen.
3. Mejorar tarjetas, formularios, estados vacíos, encabezados y navegación de los cuatro roles reutilizando `theme/` y widgets.
4. Validar pantallas pequeñas, teclado, contraste, escalado de texto e interacción; preparar icono/splash sin cambios comerciales.
5. Exportar reportes administrativos CSV con un contrato de lectura, campos y permisos acordado con integrante 1; coordinar formato con PDF del integrante 2.
6. Realizar pruebas de cuatro roles y actualizar evidencias reales con entorno, fecha y alcance; no marcar flujos remotos como probados por una captura demo.

Responsabilidad principal: theme, assets, widgets y presentación de pantallas. Coordinar main y archivos compartidos antes de editarlos. No cambiar consultas, precios, validaciones comerciales, permisos, nombres de campos ni acciones de transacción para resolver un problema visual. Conservar en formularios el campo oficial `unidad_medida` y compatibilidad de lectura.

Las funciones de catálogo/historial ya están PROD; probar regresión cuando cambie su interfaz, sin volver a implementarlas. Aceptar con pruebas de widgets apropiadas, analyze/suite por integración y evidencia física autorizada. No publicar ni modificar datos reales por esta asignación. Actualizar solo avances propios en PROGRESO.
