# Contexto del proyecto

PharmaLab gestiona catálogo, inventario por lotes, pedidos y entregas para una distribuidora de insumos médicos y sus farmacias clientes. Hay interfaces para administrador, vendedor, repartidor y cliente farmacia. El objetivo de esta preparación es permitir trabajo simultáneo de tres integrantes con agentes distintos, sin cambiar lógica ni repetir funciones ya comprobadas.

## Fuente de verdad y evidencia

El estado vigente está en [PROGRESO.md](PROGRESO.md), actualizado al 04/12/2026. Las verificaciones físicas recientes proceden del reporte explícito del usuario; no son una auditoría remota nueva. Los resultados automatizados proceden de la validación anterior de esta sesión. Código existente no equivale a función probada en producción.

La documentación histórica describe etapas diferentes. En particular, `../CORRECCIONES_PRODUCTOS_PEDIDOS_VERIFICACION.txt` registraba índice/reglas pendientes antes de la intervención manual posterior del usuario. Ese pendiente ya está resuelto. Conservar el informe como antecedente, no como lista actual de tareas. Otros documentos pueden contener instrucciones antiguas de mantenimiento de datos: no ejecutarlas sin un requerimiento y autorización nuevos.

## Entornos

- Producción: Firebase `proyecto-pharmalab`, Auth y Firestore; plan Spark. `lib/main.dart` inicializa Firebase real.
- Backend externo: código HTTP preparado para Render, Node 22 y Firebase Admin; URL por `PHARMALAB_API_URL`. La actualización recibida no certifica el estado actual de todos los endpoints de Render ni su versión desplegada.
- Pruebas: Firebase Emulator Suite y proyectos `demo-pharmalab`/`demo-pharmalab-*`. No usar exportaciones de producción como datos compartidos de trabajo.
- Demo: servicios locales y fixtures sin Firebase, utilizados por muchas pruebas Flutter. No presentar ese modo como sincronización real.

## Lecturas recomendadas

1. [Arquitectura](ARQUITECTURA.md), [modelo de datos](MODELO_DATOS.md) y [reglas de negocio](REGLAS_NEGOCIO.md).
2. [Plan de trabajo](PLAN_TRABAJO.md), [protocolo Git](PROTOCOLO_GIT.md) y [pruebas](PRUEBAS.md).
3. Documentación técnica existente: `../PEDIDOS_MULTIPLES_TRANSACCIONALES.md`, `../SEGUIMIENTO_HISTORIAL_CLIENTE.md`, `../ESTABILIDAD_INVENTARIO.md`, `../CONFIGURACION_RENDER.md`, `../NUMERACION_COMERCIAL.md`.

La planificación asigna pendientes; no autoriza por sí misma despliegues, cambios de datos reales ni integración remota.
