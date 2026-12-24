# HaqSathi

An Android app that explains constitutional rights in Pakistan in simple English and Urdu, and connects citizens with verified lawyers. It is a university semester project, built with Flutter and Supabase.

The app is in development. Only debug builds can be made, and they use the development database. The legal texts are drafts that no lawyer has checked yet.

## What works

| Who | What they can do |
|---|---|
| Citizen | Ask about rights without internet (12 draft articles), open the Emergency Guide, find a lawyer (own city first), send a request, report a lawyer, see their history, edit their profile |
| Lawyer | Apply with a licence number, answer requests, keep private cases with stages, updates, hearings and fees, see earnings, edit a public profile with the office location |
| Administrator | Approve or reject lawyers, handle reports, see recent activity |

Every screen exists in English and Urdu, in light and dark. Only the consent text is still in English alone.

## What does not work yet

The app says "Not connected yet" where the server part is missing.

- **Calling from the app:** on an accepted request, both people can share their phone number, but there is no button to call it yet.
- **The admin figure "Most searched articles":** searches are not recorded, so there is nothing to count.
- **Not built:** reading an article aloud, saving questions in History, sharing a case with a client, hearing reminders, voice notes, editing content in the app, lifting a suspension. Some of these wait for a decision, see [docs/decisions.md](docs/decisions.md).

## Set up

You need Flutter 3.50.2 or newer, the Android SDK, and an Android phone or emulator.

1. Get the packages:

   ```powershell
   flutter pub get
   ```

2. Copy `supabase.local.example.json` to `supabase.local.json`, and fill in the address and the publishable key of the development project. Ask the project owner for them. Git ignores this file. Never put a secret or service-role key in it.

3. Connect a phone, find its id, and start the app:

   ```powershell
   flutter devices
   flutter run -d <device id> --dart-define-from-file=supabase.local.json
   ```

Sign in with Google. Facebook sign-in has not been tested. Every new account is a citizen. Only an administrator can make someone a lawyer, and administrators are set in the database by hand.

**If the app stops with a configuration error:** it accepts only the development project and its current key. When the key is changed in Supabase, update its fingerprint in `lib/core/config/supabase_config.dart`.

## Check your work

```powershell
flutter analyze
flutter test -j 8
flutter build apk --debug --dart-define-from-file=supabase.local.json
```

There are about 1,200 tests. They take a few minutes, and need no internet and no database.

**If the Android build fails with "Could not close incremental caches":** the package cache is on another drive than the project. Keep it in the project folder, then run `flutter pub get` again:

```powershell
$env:PUB_CACHE = Join-Path (Get-Location).Path '.pub-cache'
```

## Where things are

| Folder | What is in it |
|---|---|
| `lib/app/` | Start, navigation, theme, language, shared widgets |
| `lib/core/` | Configuration, connection limits, Supabase client, text helpers |
| `lib/features/<name>/` | One feature each: `domain` (rules), `data` (server calls), `presentation` (screens) |
| `test/` | Same layout as `lib/`. `test/app/` tests the whole app, `test/support/` has the made-up server |
| `supabase/migrations/` | What the development database has now |
| `supabase/undo/` | Takes the newest migrations out again, one script for each |
| `supabase/tests/` | Database tests. GitHub runs the `*_test.sql` files on each push to `feature/authentication` that changes database files. On your own computer they need Docker |
| `content/sources/` | The Constitution and other official sources. Do not change them |
| `design/` | The design. It is the only source for how screens look |

## Rules

- Screens never call the server directly. They go through a repository in `data`.
- Say "saved" or "sent" only after the server has confirmed it. When the answer is lost, say so and offer a check.
- Never write names, phone numbers, or what people typed to a log.
- Every new text needs English and Urdu. List new Urdu as unreviewed in `docs/TASKS.md`.
- Do not apply SQL to a hosted database, publish, or add a paid service without the owner's approval.

## Read more

- [docs/PRD.md](docs/PRD.md): what the app must do
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): how it is built
- [docs/SUPABASE.md](docs/SUPABASE.md): database, access rules and approved texts
- [docs/USER_FLOWS.md](docs/USER_FLOWS.md): screens and navigation
- [docs/TASKS.md](docs/TASKS.md): what is done and what is open
- [docs/release_checklist.md](docs/release_checklist.md): what must happen before a release
- [docs/decisions.md](docs/decisions.md): open product decisions
- [docs/review/](docs/review/): sheets for the Urdu and legal reviewers
- [AGENTS.md](AGENTS.md): instructions for AI coding tools
