# HaqSathi

An Android app in English and Urdu that explains constitutional rights in Pakistan and connects citizens with lawyers. It is our semester project for App Development, built with Flutter and Supabase.

HaqSathi is not a government app. It gives legal information, not legal advice. The summaries of the articles are drafts, and no lawyer has checked them yet.

## What it does

- **Citizens** describe a situation and see the articles that fit, also without internet. They open the Emergency Guide, find a lawyer, send a request, follow a shared case and report a lawyer.
- **Lawyers** apply with their licence number, answer requests, keep their cases with stages, hearings and fees, and see their earnings.
- **Admins** approve or reject lawyers, handle reports, and see what happens in the app.

## Team

- Huzaifa Waheed (team lead)
- Kaleem Ullah
- Inayat Ullah

## Screens

The design has 25 screens in a 3D look. Open [the design file](design/haqsathi-3d-design.html) in a browser to see them, in light and dark, or as one phone to try. The pictures of the objects are in `assets/images/`. [The first design](design/haqsathi_design_reference_final.html) is what the app looked like before.

| For | Screens |
|---|---|
| Everyone | 01 Sign Up, 02 Privacy & Safety |
| Citizens | 07 Ask Rights, 08 Emergency Guide, 09 Nearby Lawyers, 10 My Cases & History, 14 Find a Lawyer, 15 Filter, 16 My Profile, 17 Advocate Profile, 18 Send Request, 20 Report Lawyer, 22 Offline, 23 Loading, 24 Location Off, 25 Request Sent |
| Lawyers | 03 Requests, 04 My Cases, 05 Earnings, 06 Profile, 19 New Case, 21 No Requests Yet |
| Admins | 11 Overview, 12 Verify Advocate, 13 Reports & Content |

## Run it

You need Flutter 3.50.2 or newer, the Android SDK, and an Android phone or emulator.

1. Copy `supabase.local.example.json` to `supabase.local.json`. Fill in the publishable key: in Supabase open the project `haqsathi`, then Project Settings, API Keys. Everybody uses this one project. Git ignores this file. Never put a secret key in it.
2. Get the packages and start the app:

   ```powershell
   flutter pub get
   flutter run --dart-define-from-file=supabase.local.json
   ```

3. Sign up with an email address and a password. Google, a phone code and Facebook are built too, but have to be [switched on in Supabase](docs/SUPABASE.md#ways-to-sign-in) first. Every new account is a citizen. An admin approves lawyers; the first admin is set in the database by hand.

If the app stops with a configuration error, the key was changed in Supabase: update its fingerprint in `lib/core/config/supabase_config.dart`. If the Android build says "Could not close incremental caches", put the package cache in the project folder and get the packages again: `$env:PUB_CACHE = Join-Path (Get-Location).Path '.pub-cache'`.

## Check it

```powershell
flutter analyze
flutter test -j 8
flutter build apk --debug --dart-define-from-file=supabase.local.json
```

The tests need no internet and no database. GitHub runs the database tests in `supabase/tests/` when a push changes the database files.

## Where things are

| Folder | What is in it |
|---|---|
| `lib/app/`, `lib/core/` | Start, navigation, theme, language, shared parts |
| `lib/features/<name>/` | One feature each: `domain` (rules), `data` (server and phone), `presentation` (screens) |
| `supabase/` | The database: `migrations`, `undo` scripts and `tests` |
| `content/` | The draft articles, and the Constitution they are made from |
| `docs/` | [What the app must do](docs/PRD.md), [how it is built](docs/ARCHITECTURE.md), [database](docs/SUPABASE.md), [screens and navigation](docs/USER_FLOWS.md), [decisions](docs/decisions.md) |

## Sources

- **The Constitution of Pakistan:** the [official PDF](https://www.pakp.gov.pk/wp-content/uploads/2024/07/CoP27thA.pdf), kept in `content/sources/`.
- **Helplines**, checked on 24 December 2026 on the web pages of the authorities. Nobody has called the numbers.

  | Number | For | Source |
  |---|---|---|
  | 1099 | Free legal advice, Ministry of Human Rights | [Ministry of Human Rights](https://www.mohr.gov.pk/Detail/YWRiYjU0NzktMGE2Zi00NDYyLTljNzktMTA2N2M2MjBlZWZl). The page gives no opening hours for the helpline; "Not open at night" is our wording |
  | 15 | Police emergency | [Islamabad Police](https://www.islamabadpolice.gov.pk/initiatives/-mergency-elplines), [Punjab Commission on the Status of Women](https://pcsw.punjab.gov.pk/important_helplines) |

- **City centres:** contains data from [GeoNames](https://www.geonames.org/), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). We took the coordinates of 28 cities (download of 20 December 2026) and rounded them to three decimals. GeoNames does not endorse HaqSathi.
