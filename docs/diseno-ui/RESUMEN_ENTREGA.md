# Entrega local de Diseño UI de PharmaLab

Validación del 05/12/2026 sobre `feature/diseno-ui`, base `92e8306`. Los cambios están disponibles en el árbol de trabajo para revisión. [Inventario funcional de cambios](CAMBIOS_IMPLEMENTADOS.md) · [Pruebas](PRUEBAS_UI.md) · [Evidencia](EVIDENCIAS.md).

| Actividad | Resultado alcanzado | Alcance pendiente |
| --- | --- | --- |
| 1. Banner técnico | Componente por entorno y tres pruebas de visibilidad. El comportamiento de producción está definido dentro del componente | El integrador debe conectar el componente al `builder` de `PharmaLabApp`. El aviso anterior sigue activo |
| 2. Recursos comerciales | Fotos compatibles, marcador para imágenes ausentes, ilustraciones específicas por categoría y banner enlazado al catálogo | Imágenes nuevas requieren activos y datos de presentación entregados por el equipo |
| 3. Tarjetas | Productos, pedidos, entregas e indicadores revisados con jerarquía, estados legibles y alturas variables | Verificación física sobre Android 14 y revisión de registros históricos reales autorizados |
| 4. Formularios y vacíos | Etiquetas y campos obligatorios, foco, mensajes multilineales, errores y vacíos por flujo | Escuchar etiquetas con TalkBack y comprobar teclados físicos |
| 5. Encabezados y navegación | Encabezados compartidos, destinos originales y Nuevo usuario dentro del contenido desplazable | Comprobación visual de retorno y pestañas en dispositivo físico |
| 6. Accesibilidad | Matriz AUTO de cuatro roles, cuatro anchos y tres escalas. Contraste de principales estados y acciones | Lectura y gestos de TalkBack |
| 7. Icono y splash | Identidad de Android capturada en emulador 16. Splash iOS preparado con el isotipo existente | Arranque en Android 14 físico y compilación iOS con Xcode |
| 8. CSV | Exportación administrativa de pedidos demo validada con el selector nativo de Android y pruebas de acceso | Estabilidad, Funcionalidades e integrador deben aprobar un contrato para exportaciones reales |
| 9. Pruebas | Regresión y pruebas dirigidas en Flutter, compilación e instalación del APK demo en el emulador | Completar el guion físico y la revisión de plataforma |
| 10. Evidencias | Auditoría, inventario, registros de pruebas, archivos del emulador, guía física y propuestas de integración | Añadir evidencia física posterior con SHA y datos ficticios |

## Archivos locales y coordinación

La rama y su HEAD siguen en `feature/diseno-ui` y `92e8306`. La entrega queda sin commits por instrucción de revisión. El diff previo de `pubspec.lock` conserva el hash de inicio `2e0c255e6b60eab7731bc2f88cdb8849dfd0cfb0`. El cambio previo agrega `listen` y actualiza `test_api`, en línea con la resolución del SDK instalado. Debe revisarse por separado con el integrador.

El directorio generado `build` apunta mediante un junction a un directorio de trabajo en D, con espacio para el APK y los temporales. La carpeta de evidencias contiene capturas de un emulador y una exportación demo. No forman parte de un binario de producción.

El único añadido a `docs/colaboracion/PLAN_TRABAJO.md` registra el alcance del grupo Diseño UI. Los responsables anteriores siguen en sus filas. Las dependencias y puntos de integración están en [PENDIENTES_INTEGRACION.md](PENDIENTES_INTEGRACION.md). La [guía Android](GUIA_VERIFICACION_ANDROID.md) conserva las comprobaciones físicas pendientes por pantalla.
