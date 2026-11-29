# Formularios del administrador

Cambios del 29/11/2026, preparados localmente. No se modificaron documentos operacionales ni se publicaron reglas.

El alta de producto usa las categorías existentes de Firestore. Permite capturar código, concentración, material, talla, unidades por envase, lote inicial y vencimiento, además de los campos anteriores. Estos datos corresponden a `codigo`, `concentracion`, `material`, `talla`, `unidad_por_envase` en `productos`, y a `codigo_lote` y `fecha_vencimiento` en `lotes_productos`. El producto y el lote inicial se escriben en un mismo batch. Un producto con stock inicial y control de vencimiento requiere fecha futura. El stock conserva la unidad comercial existente; no se convierte automáticamente a unidades base.

El selector de categorías está limitado al ancho disponible. Los diálogos de inventario esperan a finalizar su transición antes de liberar sus controladores.

El nuevo empleado recibe un correo generado con el primer nombre y la inicial del primer apellido: Lucas Jimenez → `lucasj@ven.pharma.com`, `lucasj@rep.pharma.com` o `lucasj@admin.pharma.com`. Las cuentas existentes conservan su correo. Si la dirección ya existe, se muestra el error de duplicado; no se sobrescribe la cuenta. La cuenta de Authentication sigue necesitando una contraseña temporal. Estos correos sirven como identificadores de acceso; el formulario no crea buzones de correo.

El cargo Administrador se admite en el alta EMP###. Solo un administrador activo puede crearlo, junto al perfil y contador vinculados. No se habilita convertir un vendedor o repartidor existente en administrador, ni cambiar el rol de un administrador existente.

## Aplicar en Firebase

La generación de correos de vendedores y repartidores no necesita reglas nuevas. **El alta de otro administrador requiere publicar las reglas actualizadas.** Para la configuración existente de Render, revisar `firestore.render.rules` y aplicar cuando corresponda:

```powershell
firebase deploy --only firestore:rules --config firebase.render.json --project proyecto-pharmalab
```

Este comando no se ejecutó. No requiere desplegar nuevamente el backend de Render.

## Verificación

- Análisis de Flutter sin problemas.
- Pruebas de captura de campos, validación de vencimiento, modelo de empleado, flujo administrativo y cierre de diálogo con teclado en 360 × 740.
- 25 pruebas de reglas con `firestore.rules` y 25 con `firestore.render.rules`, usando únicamente `demo-pharmalab-employees` en el emulador local.
