# HaqSathi: how it is built

[PRD.md](PRD.md) says what the app must do, [the design](../design/haqsathi-3d-design.html) how it looks, [SUPABASE.md](SUPABASE.md) how the database works, and [decisions.md](decisions.md) what the owner decided.

## Parts

| Part | What we use |
|---|---|
| App | Flutter 3.50.2, Dart 3.14.2, for Android. The app id is `com.huzaifawaheed.haqsathi`, with `.dev` at the end for debug builds |
| State | `flutter_riverpod` 3.5.0, also for passing the parts to each other |
| Navigation | `go_router` 18.2.0 |
| Look | `material_ui` 1.13.0 and our own parts in `lib/app/widgets/`. Fonts: Plus Jakarta Sans, Inter, Noto Nastaliq Urdu, all in the app |
| Server | Supabase (sign-in, PostgreSQL, file storage) through `supabase_flutter` 2.18.5, on the Free plan |
| Languages | English and Urdu in `lib/l10n/*.arb`, dates with `intl` |
| Phone | `url_launcher` (calls, SMS, WhatsApp, maps), `flutter_tts` (reading aloud), `flutter_local_notifications` with `timezone` (reminders), `connectivity_plus` (offline), `shared_preferences` (settings and copies for offline use), `crypto` (hashes) |
| Own Android code | Four small files in `android/app/src/main/kotlin/`, in place of a package for each: location, voice notes, speech recognition, choosing a photo, the share sheet |

Android needs JDK 17 and compile SDK 37 (Android Gradle Plugin 9.3.1, Gradle 9.5.0, Kotlin 2.4.20). The exact versions of all packages are in `pubspec.lock`. The Supabase CLI 3.6.0 comes with `npm install`.

## Folders

```text
lib/
  main.dart
  app/        start, router, theme, language, parts that many screens share
  core/       small tools without a screen: phone, places, network, text
  l10n/       the English and Urdu texts
  features/   one folder for each feature
    <name>/
      domain/        types and rules, without Flutter and without Supabase
      data/          reads and writes: server, phone, files in the app
      presentation/  screens and their state
assets/       fonts, pictures, privacy policy, terms, reviewed articles
design/       the design, and the tool that draws the icon font
supabase/     database: migrations, undo scripts, tests
test/         tests, in the same folders as lib/
```

## How a screen gets its data

Screen → controller (Riverpod) → repository → Supabase or the phone.

- A screen never talks to the server itself. A repository turns the answer into typed, unchangeable objects.
- Every server call has a time limit. Loading, empty, error and offline have their own look, and a button to try again.
- A request, a report, a rating or a case is sent with an id that the app chose. So nothing arrives twice when the answer is lost.
- The server decides what an account may do. The router only hides what would be refused anyway.
- Signing out, or another account, removes everything private from the phone and from memory.

## Who sees which screens

The router asks the server for the role and the state of the account. Citizens have Rights, Emergency, Lawyers and History; lawyers Requests, Cases, Earnings and Profile; administrators Overview, Lawyers, Reports and Content. Ask Rights, the Emergency Guide, the terms and the privacy policy open without an account. All addresses are in [USER_FLOWS.md](USER_FLOWS.md).

## Privacy on the phone

- **Location:** read once after a tap, kept in memory for sorting, never sent and never saved. The distance is computed on the phone. Only the family SMS can hold a link to the place, and the person sends it.
- **Questions:** matched on the phone, without AI. A signed-in citizen's question is saved in the account, for History.
- **Voice notes and photos of bar cards:** in private file storage, see [SUPABASE.md](SUPABASE.md). A photo is made smaller first, without its hidden data such as the place.
- **Documents:** the app passes a chosen file to another app and does not keep it.
- **Reminders:** set on the phone, without the exact-alarm permission.

## The articles

The official text comes from the PDF in `content/sources/`. The summaries in `content/articles_draft_UNREVIEWED.json` are drafts. Only a debug build has them, each marked "Not reviewed yet". Any other build has only the articles in `assets/content/articles_reviewed.json`, which is empty until somebody has reviewed one. An administrator can record a review on the Content page; it counts only while the text stays the same.

## Checks

```powershell
dart format lib test
flutter analyze
flutter test -j 8
flutter build apk --debug --dart-define-from-file=supabase.local.json
```

The tests use invented data and no internet. They also draw every screen in both languages, light and dark, on narrow phones and with large text, and check that nothing is cut off, that everything has 48 dp to tap, and that the contrast is high enough. The database has its own tests on GitHub.
