param([switch]$Demo)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Join-Path $PSScriptRoot '..')
if (!(Test-Path 'android/app/google-services.json')) { throw 'Falta android/app/google-services.json del proyecto Firebase existente. No usar otro proyecto.' }
if (!(Test-Path 'lib/firebase_options.dart')) { throw 'Falta lib/firebase_options.dart del proyecto Firebase existente.' }
$hasKey = Test-Path 'android/key.properties'
if (!$hasKey -and !$Demo) { throw 'Configura android/key.properties para firma propia (ver guia). Para demo academica con firma debug: usa -Demo.' }
if (!$hasKey) { Write-Warning 'APK RELEASE con firma DEBUG: solo demostracion academica. No distribuir como version formal.' }
& flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get fallo.' }
& flutter build apk --release --dart-define=PHARMALAB_DEPLOYMENT=render --dart-define=PHARMALAB_API_URL=https://pharmlab-api.onrender.com
if ($LASTEXITCODE -ne 0) { throw 'Compilacion fallida. No entregar un APK anterior.' }
$apk = Get-Item 'build/app/outputs/flutter-apk/app-release.apk' -ErrorAction Stop
Write-Host "APK generado: $($apk.FullName)"
Get-FileHash -Algorithm SHA256 -LiteralPath $apk.FullName
