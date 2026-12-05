# Auditoría de Diseño UI de PharmaLab

Inspección inicial el 04/12/2026 en `feature/diseno-ui`, base `92e8306`. La copia ya incluía A1 sin commit. El lockfile tenía dos diferencias previas, alta transitiva de `listen` y cambio de `test_api`. Se conserva esa diferencia local fuera de la entrega UI. La matriz parte de la inspección del código y se complementa con [resultados de entrega](RESUMEN_ENTREGA.md).

La reanudación del 05/12 confirmó que ya estaban corregidos los desbordamientos del pie de historial del cliente a 320 px con 1,6× y 390 px con 2×, y del encabezado de sección del administrador a 320 px con 2×. La matriz volvió a comprobar los 48 escenarios por rol, ancho y escala. Dos pruebas de cliente y una de vendedor requirieron desplazarse hasta su contenido perezoso. Se mantuvieron los escenarios y se comprobó que sus objetivos puedan pulsarse. Las tarjetas de entrega conservaron el número de pedido como texto visible independiente y recuperaron los flujos de vendedor y repartidor.

| Actividad | Estado inicial y superficie | Aceptación y riesgo |
| --- | --- | --- |
| 1. Diagnóstico | Parcial. `main.dart` monta el aviso global en el builder, incluido el uso de Firebase real. Existen entradas demo y emulador | Matriz de visibilidad por entorno. Riesgo alto en arranque compartido |
| 2. Recursos | Parcial. `product_image.dart`, `category_visuals.dart`, banner de inicio y activos PNG/SVG | Mantener correspondencias de imágenes y navegación. Riesgo de identificar erróneamente una variante |
| 3. Tarjetas | Parcial. ProductCard y QuantityStepper en progreso local. OrderListTile, DeliveryCard y KPI existentes | Probar estados, nulos, texto y acciones. Riesgo en contratos de datos históricos |
| 4. Formularios y estados | Parcial. Controles compartidos y pantallas con layout desplazable, con excepciones | Pruebas con teclado, errores y estados vacíos. Riesgo de cambiar validadores |
| 5. Encabezados y navegación | Parcial. Encabezados por rol y shells existentes | Verificar destinos y retorno, sin superponer acciones. Riesgo de perder estado de pestañas |
| 6. Accesibilidad | Parcial. A1 cubre dos anchos y tres escalas | Ampliar matriz y recorrer cada rol. Riesgo de recorte y foco |
| 7. Identidad nativa | Parcial. Android manifiesta un recurso propio y usa tema de lanzamiento genérico. iOS tiene catálogo de imágenes | Inspección de recursos y arranque en frío. Riesgo de recorte o incompatibilidad de API |
| 8. CSV | Pendiente de coordinación. Dashboard usa agregados y listas acotadas | Serializador y fixtures, contrato de períodos/columnas y revisión de acceso. Riesgo de divulgar datos o etiquetar mal históricos |
| 9. Pruebas | Parcial. Suites demo por rol y pruebas de widgets | Ejecutar dirigidas y suite completa. Evidencia física separada |
| 10. Evidencias | Parcial. Documentación colaborativa histórica | Registrar comandos, entorno, SHA y distinción entre AUTO, FÍSICO y PROD |
