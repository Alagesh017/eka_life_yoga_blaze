# Single-threaded release build — avoids Windows file locks on flutter_assets / R8.
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

Write-Host "Stopping Gradle daemons..."
Push-Location android
& .\gradlew.bat --stop 2>$null
Pop-Location

Write-Host "Flutter clean + pub get..."
flutter clean
flutter pub get

Write-Host "Materializing release flutter_assets..."
flutter build bundle --release

Write-Host "Assembling release APK..."
flutter build apk --release

Write-Host "Done. APK: build\app\outputs\flutter-apk\app-release.apk"