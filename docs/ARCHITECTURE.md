# HaqSathi architecture

Status: proposed implementation blueprint; owner confirmed Flutter and Supabase, other choices are Phase 0 proposals. PRD governs scope; HTML governs appearance; SUPABASE.md governs proposed backend contracts.

## Stack and constraints
- Flutter stable / Dart; Android first on Windows, physical device via wireless ADB. iOS only when macOS available. Pin resolved versions via pubspec.lock; inspect installed SDK and compatibility rather than guessing versions.
- Proposed: flutter_riverpod (state and dependency injection), go_router (role shells and guarded routes), supabase_flutter (Auth/Postgres/Realtime), flutter_localizations + ARB + intl, local reviewed JSON, shared_preferences for non-sensitive settings. Evaluate SQLite/Drift only for approved offline history; sensitive cached text requires secure storage design and account isolation.
- Feature-specific packages to verify before adding: geolocator, url_launcher, share_plus, speech_to_text, flutter_tts, flutter_local_notifications, timezone, file_picker (only if approved), chart package only if standard widgets cannot satisfy charts. No Dio/GetIt alongside Riverpod by default; no Firebase, React Native, NativeWind or WebView rendering of mockups.
- Record resolved package versions and any changes here as installed; do not pre-pin unverified releases. Use free-tier services only; see backend decision gates.
- Added on 2026-12-24 with the owner's approval, for hearing reminders: flutter_local_notifications 23.2.0 and timezone 0.11.2. The first one needs compile SDK 37 and core library desugaring, both set in `android/app/build.gradle.kts`. Reminders are set on the phone, without exact alarms.

## Phase 1 resolved baseline (2026-12-14)
- Flutter 3.50.2 stable / Dart 3.14.2; JDK 17.0.21; Android SDK platforms 35, 36 and 37; Android Gradle Plugin 9.3.1 / Gradle 9.5.0 / Kotlin Gradle Plugin 2.4.20 (Flutter-generated baseline).
- Resolved Dart dependencies are locked in `pubspec.lock`: `material_ui` 1.13.0, `flutter_riverpod` 3.5.0, `go_router` 18.2.0, `supabase_flutter` 2.18.5, `intl` 0.20.3, plus Flutter SDK localization support.
- Supabase CLI 3.6.0 is a project-local npm dev dependency in `package.json` / `package-lock.json`. `supabase init` generated `supabase/config.jsonc`.
- The existing hosted project's URL and publishable key are supplied locally in ignored `supabase.local.json` and passed using `--dart-define-from-file`; the Android app initializes Supabase before `ProviderScope`. A GET to `/auth/v1/settings` with the publishable key returned HTTP 200. No user auth, database access, or schema deployment was performed.
- Kotlin initially failed because the default Pub cache was on C: while the project was on D:. The stack trace showed `IllegalArgumentException: this and base files have different roots` from a Kotlin plugin source in Pub cache. Setting process-level `PUB_CACHE` to the ignored workspace `.pub-cache/` resolved package paths; the debug APK then built and launched on the wireless Android device. Do not move the project or change global settings to work around this.
- Keep `PUB_CACHE` on the project drive in each PowerShell session. See the root README for commands. This keeps Dart package sources and the Android project on the same Windows volume.
- Flutter's generated Android application ID remains `com.example.haqsathi`; replace it with an owner-approved unique ID before release signing.
- A local Supabase CLI config exists, but the local service stack is blocked until an existing compatible container runtime is available. The owner asked us not to install Docker. No remote project was created by this work; an owner-provided hosted project is configured for the client only.

## Layout
```text
lib/
  main.dart
  app/                 # bootstrap, router, session, role shells
  core/                # theme, errors, config, reusable widgets, platform services
  l10n/                # app_en.arb, app_ur.arb
  features/
    auth/ profile/ rights/ emergency/ discovery/ requests/
    cases/ earnings/ admin/ settings/
      domain/          # pure Dart entities, repository interfaces, business rules
      data/            # DTOs, local/remote sources, repository implementations
      presentation/    # screens, widgets, providers/controllers
assets/                # approved fonts/icons/reviewed content only
supabase/              # config, migrations, seed, tests
 test/                 # unit, widget, fixtures (mirror feature paths)
integration_test/
```
Create directories only when used. Domain has no Flutter or Supabase imports. Data implements domain; presentation consumes domain via Riverpod controllers; use cases only for nontrivial or reused operations. Composition root wires implementations using providers and test overrides. Never let widgets issue database calls. Immutable entities and typed DTOs; explicit parsing, enum mapping and time/money units. Avoid base classes and generic CRUD abstractions without need.

## Data and UI flow
Widget -> controller -> domain operation/repository contract -> repository implementation -> Supabase or local source -> typed result -> immutable UI state. Controllers expose loading/data/empty/error/offline and pending mutations; disable duplicate submissions; refresh on retry. Map provider exceptions to safe localized errors; log only redacted diagnostic metadata. Dispose subscriptions and clear private state on sign-out, account switch or role revocation. Do not cache other users' sensitive data. Server is authority for protected state and fee metrics.

## Routing
GoRouter auth/session gate reads trusted server role and verification status; citizen shell (Rights, Emergency, Lawyers, History), lawyer shell (Requests, Cases, Earnings, Profile), admin console (Overview, Lawyers, Reports, Content). Preserve tab state; supporting routes push onto correct stack. Deep links and OAuth callbacks must be validated; UI guards do not replace RLS. Pending lawyers see verification status and resubmit workflow, not privileged workspace. Emergency and rights offline availability before authentication is a proposal requiring owner confirmation. Route map in USER_FLOWS.md.

## Visual and accessibility implementation
Read design/haqsathi_design_reference_final.html directly for each screen. Preserve forest green, gold, mint, dark equivalents and approved typography (Plus Jakarta Sans, Inter, Noto Nastaliq Urdu); use ThemeData and semantic tokens extracted from HTML. Do not implement fake status bars, phone frames, reference filter toolbar or print controls. Use actual system insets, accessible labels, at least 44 logical-pixel touch targets (48 preferred), scalable fonts, Directionality via locale, flexible constraints and scrolling. Bundle legally usable fonts for offline use, verify Urdu line height and TTS availability. Check light/dark, 320/360/390/600 widths, large text, keyboard and RTL. No fabricated sample data in release.

## Offline and platform boundaries
Reviewed versioned content and emergency guidance available without network; local search normalizes English/Urdu and uses deterministic ranking with no-match fallback. Do not send personal narratives to AI. Optional simplification uses only approved article text via trusted server after cost approval. History local queue and sync proposed subject to privacy/retention approval; no offline case/request/fee writes in baseline. Use device GPS in memory only; city fallback; SMS/call/share/directions use OS intents with user confirmation. Local hearing reminders reschedule/cancel on edits and sign-out; verify permission denial and timezone behavior. No background push requirement.

## Verification
Use skills under .agents/skills, fake repositories for unit/widget tests and isolated Supabase fixtures for integration. Format changed Dart files, flutter analyze, flutter test, targeted integration tests on actual device, flutter build apk --debug at phase gates. Check migrations and RLS using local Supabase tests; verify deployed staging independently. Record command, result, target and blockers in TASKS.md. No claim of pass without evidence.
