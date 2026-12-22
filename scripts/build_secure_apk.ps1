# Script local de build Android durci (R8/ProGuard + obfuscation Dart + empreinte SHA-256)
# Ne déploie PAS automatiquement et ne fait PAS de git push.

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $ProjectRoot

if (-not (Test-Path ".env")) {
    Write-Error "Fichier .env introuvable. Crée .env avec GEMINI_API_KEY=... avant de compiler."
    exit 1
}

Write-Host "[1/3] Exécution des tests de sécurité..." -ForegroundColor Cyan
flutter test test/security_test.dart
if ($LASTEXITCODE -ne 0) {
    Write-Error "Les tests de sécurité ont échoué."
    exit $LASTEXITCODE
}

Write-Host "[2/3] Compilation APK release obfusqué (R8 + Dart --obfuscate)..." -ForegroundColor Cyan
flutter build apk --release `
    --obfuscate `
    --split-debug-info=build/app/outputs/symbols `
    --dart-define-from-file=.env
if ($LASTEXITCODE -ne 0) {
    Write-Error "La compilation de l'APK a échoué."
    exit $LASTEXITCODE
}

$ApkPath = "build\app\outputs\flutter-apk\app-release.apk"
if (-not (Test-Path $ApkPath)) {
    Write-Error "APK introuvable à $ApkPath"
    exit 1
}

Write-Host "[3/3] Génération de l'empreinte d'intégrité SHA-256..." -ForegroundColor Cyan
$Hash = (Get-FileHash -Path $ApkPath -Algorithm SHA256).Hash.ToLower()
Set-Content -Path "build\app\outputs\flutter-apk\SmartBudget-BF.apk.sha256" -Encoding Ascii -Value "$Hash  SmartBudget-BF.apk"

Write-Host "Build sécurisé terminé (NON déployé)." -ForegroundColor Green
Write-Host "APK     : $ApkPath"
Write-Host "SHA-256 : $Hash"
Write-Host "Symboles: build\app\outputs\symbols (à conserver en privé, ne pas commiter)"
