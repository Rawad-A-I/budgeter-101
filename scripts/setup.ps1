# Budgeter 101 project setup (requires Flutter already on PATH)
# Install Flutter manually first: https://docs.flutter.dev/get-started/install/windows

$ErrorActionPreference = "Stop"

$flutterBin = Join-Path $PSScriptRoot "..\flutter_windows_3.44.4-stable\flutter\bin"
if (-not (Test-Path (Join-Path $flutterBin "flutter.bat"))) {
    $flutter = Get-Command flutter -ErrorAction SilentlyContinue
    if (-not $flutter) {
        Write-Error "Flutter not found. Add flutter_windows_3.44.4-stable\flutter\bin to PATH."
    }
} else {
    $env:Path = "$flutterBin;$env:Path"
}

Push-Location "$PSScriptRoot\..\budgeter_101"

if (-not (Test-Path "android")) {
    flutter create . --project-name budgeter_101 --org com.budgeter101
}

flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test

Write-Host "Done. Run: flutter run"
Pop-Location
