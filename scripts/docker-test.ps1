# Run Budgeter 101 setup, analyze, and tests inside Docker (no local Flutter needed).
# Requires Docker Desktop running.

$ErrorActionPreference = "Stop"
$Root = Split-Path $PSScriptRoot -Parent
$Image = "ghcr.io/cirruslabs/flutter:stable"

Write-Host "Pulling $Image (if needed)..."
docker pull $Image

docker run --rm `
  -v "${Root}:/app" `
  -w /app/budgeter_101 `
  $Image `
  bash -c @"
set -e
if [ ! -d android ]; then
  flutter create . --project-name budgeter_101 --org com.budgeter101
fi
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
"@

Write-Host "Done."
