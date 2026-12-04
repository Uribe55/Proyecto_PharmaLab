# Protocolo Git y versión base común

## Situación inicial

El 04/12/2026 se encontró `main` en `06d4b8d` con correcciones locales todavía sin commit. Esas correcciones ya tienen validación automatizada y el usuario confirmó los flujos físicos descritos en PROGRESO. Clonar el remoto o ramificar desde ese HEAD sin incorporar los cambios locales dejaría fuera las correcciones.

Esta preparación no hace commits, tags, push, merges ni crea ramas remotas. No modificar `.git` manualmente ni usar `reset --hard`, `clean -fd` o restauraciones masivas para «limpiar» la base.

## 1. Fijar la base en el equipo que contiene las correcciones

Ejecutar desde la raíz. Revisar cada archivo antes de añadirlo; el primer commit corresponde al trabajo previo, el segundo a esta preparación documental. No usar `git add .` ni incluir cuentas de servicio, `.env`, exportaciones Firebase, cachés o claves de firma.

```powershell
git status --short
git branch --show-current
git diff --check
git diff --stat
git diff
flutter analyze
flutter test
```

Debe seguir siendo `main`. Si hay cambios adicionales del equipo o la rama difiere, revisar antes de continuar; no hacer checkout forzado. Los comandos de pruebas son una comprobación del futuro commit, no una afirmación de ejecución en esta tarea documental.

Tras revisar las correcciones previas y los archivos nuevos:

```powershell
git add -- firebase.json firebase.render.json firestore.rules firestore.render.rules functions/src/inventory.js functions/test/admin_inventory.rules.cjs functions/test/client_tracking.rules.cjs functions/test/inventory.test.js lib/data/datasources/firestore_order_reader.dart lib/data/repositories/catalog_repository.dart lib/data/mappers/firestore_product_fields.dart lib/screens/administrador/admin_catalog_maintenance_screen.dart lib/services/pharma/catalog.dart lib/services/pharma_service.dart lib/viewmodels/order_history_view_model.dart test/client_order_history_test.dart test/firestore_product_fields_test.dart docs/CORRECCIONES_PRODUCTOS_PEDIDOS_VERIFICACION.txt
git diff --cached --check
git diff --cached
git commit -m "fix: normaliza unidad de producto y configura indice de pedidos"
git add -- AGENTS.md docs/colaboracion
git diff --cached --check
git diff --cached
git commit -m "docs: prepara base colaborativa verificada al 2026-12-04"
git status --short
git rev-parse HEAD
```

`firestore.indexes.json` ya está versionado y debe permanecer en el commit resultante aunque no aparezca en el diff. Confirmar:

```powershell
git ls-files --error-unmatch firestore.indexes.json
git show HEAD:firestore.indexes.json
```

Con árbol limpio, anotar el SHA resultante como `BASE_SHA` en el acuerdo del equipo. Los tres deben partir de ese mismo SHA, no de una copia anterior ni de un main que avance después. La base común es un commit de Git, no una versión nueva del APK ni un despliegue.

Si `origin/main` tiene cambios adicionales, no sobrescribirlo: el integrador debe revisar e integrar mediante PR y volver a fijar un SHA común. Compartir la base por push/PR solo después de autorización explícita. Un `git push origin main` no forma parte automática de este protocolo.

## 2. Clonar y crear la rama de cada integrante

Después de que el integrador publique con autorización el commit base y comunique su SHA:

```powershell
git clone https://github.com/Uribe55/Proyecto_PharmaLab.git
cd Proyecto_PharmaLab
git fetch origin
$baseSha = 'REEMPLAZAR_POR_SHA_COMUN'
git show --no-patch --oneline $baseSha
git switch -c feature/estabilidad $baseSha
flutter pub get
flutter analyze
flutter test
```

Integrante 2 sustituye el comando `git switch` por `git switch -c feature/funcionalidades $baseSha`; integrante 3 por `git switch -c feature/diseno-ui $baseSha`. Ejecutar solo el correspondiente, no los tres. Verificar `git branch --show-current` y leer AGENTS.md/rol antes de pedir trabajo al agente.

No compartir el mismo directorio de trabajo entre agentes concurrentes de ramas distintas. Cada integrante utiliza su clon. Los worktrees son una alternativa local si se acuerdan y separan por directorio, nunca cambiar la rama bajo un agente activo.

## 3. Trabajo diario y actualización desde main

Commits pequeños, un objetivo por commit; registrar pruebas y archivos. Revisar `git diff` y `git diff --cached` antes de confirmar. No incluir cambios ajenos. Actualizar PROGRESO con evidencia y pendientes propios.

Con árbol limpio, y cuando se autorice una integración local de main:

```powershell
git fetch origin
git branch respaldo/antes-actualizar-main
git merge origin/main
flutter analyze
flutter test
```

Usar un nombre único de respaldo si ya existe. Conservar historia compartida; no rebase/force-push de ramas publicadas sin acuerdo. Si hay conflictos, revisar ambos lados con sus responsables, conservar las invariantes y resolver por intención, no mediante «aceptar todo lo nuestro/lo ajeno». Añadir archivos resueltos, revisar el diff y concluir el merge solo después de aprobar la resolución. Ejecutar pruebas del área además de analyze/suite Flutter. Si se abandona un merge recién iniciado, `git merge --abort` únicamente con conocimiento de ese estado.

## 4. PR e integración

Publicar la rama solo con autorización; entonces, por ejemplo para integrante 1:

```powershell
git push -u origin feature/estabilidad
```

Abrir PR hacia `main` desde la interfaz de GitHub. Incluir problema, comportamiento final, archivos compartidos, contrato acordado, comandos/resultados, evidencia AUTO/PROD, riesgos y pendientes. Nunca adjuntar credenciales o datos personales reales.

Un compañero revisa y el integrador integra un PR por vez con autorización. Antes: pruebas de la rama y revisión de seguridad/contratos; después: analyze, suite Flutter y pruebas de reglas/backend afectadas en main. Los demás actualizan sus ramas. Un merge no autoriza desplegar ni implica que una prueba física pendiente haya pasado.
