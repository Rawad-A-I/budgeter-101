# Start Budgeter 101 web preview at http://localhost:8080 via Docker.
# Requires Docker Desktop running. Press Ctrl+C to stop.

$ErrorActionPreference = "Stop"
$Root = Split-Path $PSScriptRoot -Parent
$Image = "ghcr.io/cirruslabs/flutter:stable"

Write-Host "Pulling $Image (if needed)..."
docker pull $Image

Write-Host "Starting web server at http://localhost:8080 ..."
docker run --rm -it `
  -p 8080:8080 `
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
flutter run -d web-server --web-port=8080 --web-hostname=0.0.0.0
"@
