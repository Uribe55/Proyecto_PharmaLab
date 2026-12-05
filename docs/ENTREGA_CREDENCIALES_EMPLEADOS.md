# Alcance de entrega: gestión de empleados con contraseña asignada

Decisión del responsable: posponer recuperación administrativa y cambio obligatorio de contraseña de empleados para una futura iteración. El administrador define la contraseña al dar de alta la cuenta. Firebase Authentication conserva la contraseña; no se almacena en Firestore.

- Alta nueva: `usuarios.credencial_estado = normal`. Se conserva transacción EMP/UID/contador, roles, edición, activación y desactivación.
- Interfaz: retirar restablecimiento y cambio obligatorio de empleados. La recuperación de correo para farmacias (preexistente) permanece; los correos institucionales de empleados no reciben enlaces desde la app.
- Backend: no se exponen los dos endpoints de credenciales; se conserva el módulo histórico y sus verificaciones para no debilitar el acceso a pedidos/logística. Las pruebas internas del módulo no representan una funcionalidad entregada. La API integrada de FCM y pedidos no se altera.
- Reglas: el único cambio de permisos es exigir `normal` en el alta transaccional autorizada por administrador, en ambas variantes. Las credenciales antiguas `temporal`, `error`, `restableciendo` y `cambiando` siguen restringidas. Se conserva `credencial_desde` para invalidar sesiones previas, así como la auditoría histórica.
- No se modifica automáticamente ningún documento existente ni se cambia ninguna contraseña en producción. Para la demostración, crear una cuenta nueva autorizada; desactivar el empleado de prueba que quedó en error, sin eliminar historial. No marcar `normal` manualmente una cuenta cuya operación fue incierta. Revisar individualmente cuentas antiguas pendientes antes de recuperarlas por un procedimiento autorizado.

Validación requerida en copia integrada: `flutter analyze`, `flutter test test/employee_model_test.dart`, pruebas de empleados en ambas reglas, integración de rutas retiradas y regresión HTTP. Publicar backend y reglas del mismo commit revisado antes de probar un alta en producción. No afirmar que se ha completado la validación física hasta ejecutarla.
