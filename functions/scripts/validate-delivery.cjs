"use strict";
// Ejecución exclusivamente con emuladores locales iniciados mediante validar.ps1.
const {spawnSync} = require('node:child_process');
const assert = require('node:assert/strict');
const path = require('node:path');
const mode = process.argv[2];
assert.ok(['primary', 'regression'].includes(mode));
const port = mode === 'primary' ? 8080 : 8085;
assert.match(process.env.FIRESTORE_EMULATOR_HOST || '', new RegExp(`^(127\\.0\\.0\\.1|localhost):${port}$`));
assert.ok(!process.env.GOOGLE_APPLICATION_CREDENTIALS, 'No se permiten credenciales reales');
if (mode === 'primary') assert.match(process.env.FIREBASE_AUTH_EMULATOR_HOST || '', /^(127\.0\.0\.1|localhost):9099$/);
for (const name of ['GCLOUD_PROJECT', 'GOOGLE_CLOUD_PROJECT', 'FIREBASE_PROJECT_ID']) {
  if (process.env[name]) assert.ok(process.env[name].startsWith('demo-'), 'Solo proyecto demo');
}
const env = {...process.env, FIRESTORE_EMULATOR_HOST:`127.0.0.1:${port}`};
for (const key of ['PHARMALAB_EMPLOYEE_RULES', 'INVENTORY_RENDER', 'PHARMACY_RENDER']) delete env[key];
if (mode === 'primary') env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
else delete env.FIREBASE_AUTH_EMULATOR_HOST;
function run(files, extra = {}, flags = []) {
  const args = ['--test','--test-concurrency=1', ...flags, ...files.map(f => 'test/' + f)];
  const r = spawnSync(process.execPath, args, {cwd:path.join(__dirname,'..'), stdio:'inherit', env:{...env,...extra}});
  if (r.error) throw r.error;
  if (r.status !== 0) process.exit(r.status || 1);
}
if (mode === 'primary') {
  assert.ok(env.npm_execpath, 'Ejecuta desde npm run test:delivery-primary');
  run(['employee_access.unit.cjs','employee_credentials.unit.cjs','inventory.test.js','notifications.test.js']);
  run(['employee_credentials.integration.cjs','http.test.js']);
  run(['employees.rules.cjs','spark_checkout.rules.cjs']);
  run(['employees.rules.cjs'], {PHARMALAB_EMPLOYEE_RULES:'render'});
  if (env.PHARMALAB_FULL_REGRESSION === '1') {
    // El callable autenticado requiere el emulador Functions, no arrancado aquí.
    // El nombre completo puede incluir el archivo en versiones recientes de Node.
    // Excluir explícitamente el caso; una inclusión negativa también puede
    // coincidir con el nombre del archivo y acabar ejecutándolo.
    run(['orders.test.js'], {}, ['--test-skip-pattern=callable autenticado en emuladores confirma y recupera resultado']);
  }
} else {
  run(['admin_inventory.rules.cjs','admin_pharmacy.rules.cjs','client_tracking.rules.cjs','logistics.rules.cjs']);
  run(['admin_inventory.rules.cjs','admin_pharmacy.rules.cjs'], {INVENTORY_RENDER:'1', PHARMACY_RENDER:'1'});
}
