# Budgeter 101

Offline-first Android budgeting app: track transactions, analyze spending, and plan monthly budgets (caps + envelopes).

## Prerequisites

Install Flutter stable (3.3+): https://docs.flutter.dev/get-started/install/windows

If automated download fails on your network, manually download the Windows zip from:
https://docs.flutter.dev/get-started/install/windows#get-the-flutter-sdk

Extract to `C:\Users\rawad\flutter` (or anywhere) and add `flutter\bin` to PATH.

## Docker (no local Flutter)

Requires [Docker Desktop](https://www.docker.com/products/docker-desktop/) running.

**Run tests + analyze:**

```powershell
.\scripts\docker-test.ps1
```

**Interactive web preview** at http://localhost:8080:

```powershell
.\scripts\docker-web.ps1
```

First run pulls `ghcr.io/cirruslabs/flutter:stable` (~2 GB) and runs `build_runner` — allow several minutes.

## Quick setup (local Flutter)

From repo root:

```powershell
.\scripts\setup.ps1
```

Or manually from `budgeter_101/`:

```bash
flutter create . --project-name budgeter_101 --org com.budgeter101
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

## Run

```bash
flutter run
```

## Build APK

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

## Features (v1)

- Multiple accounts (cash, bank, credit, savings)
- Income, expense, and transfer transactions
- Category spending reports (pie + 6-month bar chart)
- Hybrid monthly budget: cap mode + envelope mode
- Budget wizard with 3-month rolling average suggestions
- Envelope money moves with audit log
- JSON + CSV export via share sheet
- Optional 4-digit PIN lock
- Onboarding flow
- Fully offline — no login, no cloud

## Architecture

- Flutter + drift (SQLite) + Riverpod + go_router
- Repository pattern over drift DAOs
- Amounts stored as integer cents
