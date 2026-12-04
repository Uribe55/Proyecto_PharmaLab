# Integrante 2: funcionalidades

Rama `feature/funcionalidades`, desde el SHA común. Leer [plan](../PLAN_TRABAJO.md), [arquitectura](../ARQUITECTURA.md) y [progreso](../PROGRESO.md).

## Punto de partida

Hay caché Firestore y un intento de checkout persistido por UID en SQLite. El carrito permanece en memoria, la cola SyncService es demo y los avisos no son FCM. No reemplazar el checkout idempotente ni presentar esas piezas como offline general terminado.

## Pendientes

1. Proponer y acordar con integrante 1 un contrato offline durable: acciones permitidas, identidad, almacenamiento, reintentos, conflictos y cierre de sesión. Implementar después del acuerdo.
2. Integrar FCM con manejo de permisos y ciclo de vida; validar recepción en primer/segundo plano y app cerrada. Coordinar arranque/UI con integrante 3.
3. Verificar sesión Auth, restauración de perfil y carrito por separado entre reinicios y cambios de usuario; completar brechas sin mezclar farmacias.
4. Generar comprobantes PDF con datos históricos autorizados; acordar fuente de datos con integrante 1 y presentación con integrante 3.
5. Probar desconexión/reconexión y rendimiento Android físico; completar README/documentación técnica con evidencia y límites.

Responsabilidad principal: carrito, sincronización, notificaciones, persistencia local y PDF. Registrar contrato antes de tocar main, dependencias, gateway, reglas o backend. FCM puede requerir servicios externos: preparar cambios locales revisables; publicación requiere autorización separada. No rehacer catálogo/historial ya PROD ni cambiar FEFO, transacciones o idempotencia unilateralmente.

Aceptar con pruebas de aislamiento, reinicio, recuperación y ausencia de duplicación. Registrar AUTO y PROD por separado y actualizar solo avances propios.
