param([switch]$Full, [switch]$InstallDependencies)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Join-Path $PSScriptRoot '..')
function Run-Checked([string]$Program, [string[]]$Arguments) {
    Write-Host "`n=== $Program $($Arguments -join ' ') ==="
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "Fallo $Program (codigo $LASTEXITCODE). No desplegar." }
}
$names = @('GOOGLE_APPLICATION_CREDENTIALS','GCLOUD_PROJECT','GOOGLE_CLOUD_PROJECT','FIREBASE_PROJECT_ID','FIRESTORE_EMULATOR_HOST','FIREBASE_AUTH_EMULATOR_HOST','PHARMALAB_FULL_REGRESSION')
$previous = @{}
foreach ($name in $names) {
    $previous[$name] = [Environment]::GetEnvironmentVariable($name,'Process')
    [Environment]::SetEnvironmentVariable($name,$null,'Process')
}
try {
    if ($Full) { $env:PHARMALAB_FULL_REGRESSION = '1' }
    Run-Checked 'flutter' @('pub','get')
    Run-Checked 'flutter' @('analyze')
    Run-Checked 'flutter' @('test')
    if ($InstallDependencies -or !(Test-Path 'functions/node_modules/firebase-admin/package.json') -or !(Test-Path 'functions/node_modules/@firebase/rules-unit-testing/package.json')) {
        Run-Checked 'npm.cmd' @('--prefix','functions','ci')
    }
    # No usar --force ni modificar dependencias durante la validacion.
    # Ejecutar con los emuladores anteriores detenidos (8080/9099/8085).
    Run-Checked 'firebase.cmd' @('emulators:exec','--only','auth,firestore','--config','firebase.bloque3-test.json','--project','demo-pharmalab','npm.cmd --prefix functions run test:delivery-primary')
    Run-Checked 'firebase.cmd' @('emulators:exec','--only','firestore','--config','firebase.logistics-test.json','--project','demo-pharmalab','npm.cmd --prefix functions run test:delivery-regression')
    Write-Host 'VALIDACION AUTOMATIZADA COMPLETADA. Falta audit, despliegue autorizado y pruebas fisicas.' -ForegroundColor Green
    Write-Host 'Auditoria: npm.cmd --prefix functions audit --omit=dev'
} finally {
    foreach ($name in $names) { [Environment]::SetEnvironmentVariable($name,$previous[$name],'Process') }
}
