# HaqSathi

Android-first Flutter client using Riverpod, GoRouter, and Supabase. The current app is the initial shell; backend schema and authentication features remain pending the approved Phase 2 work.

## Configure Supabase locally

The ignored `supabase.local.json` file contains the Supabase project URL and publishable key. It is read at build time through Dart environment defines and must not contain a secret or service-role key. Keep the file local; it is excluded from Git.

## Run on the wireless Android device

In PowerShell, from the repository root:

```powershell
$env:PUB_CACHE = Join-Path (Get-Location).Path '.pub-cache'
flutter run -d 'adb-B67LTW6XKJAQTCGI-JdyMsY._adb-tls-connect._tcp' --debug --dart-define-from-file=supabase.local.json
```

Use `flutter devices` to check the currently connected device ID. Keep `PUB_CACHE` on the project drive; this workspace is on `D:` and the default cache on `C:` caused a Windows Kotlin incremental-cache failure.

## Local checks

```powershell
$env:PUB_CACHE = Join-Path (Get-Location).Path '.pub-cache'
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --dart-define-from-file=supabase.local.json
```

Local Supabase services and isolated migration/RLS tests require an existing Docker-compatible runtime. Docker is not installed for this project. Do not deploy migrations without owner approval.
