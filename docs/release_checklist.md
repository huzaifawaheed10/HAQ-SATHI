# Release checklist

What must happen before anyone outside the team gets HaqSathi. Work from top to bottom: the first two parts decide how the rest is done.

Written on 2026-12-23. At that time only debug builds could be made, on purpose.

## 1. Legal content and texts

A mistake here can harm someone in trouble with the police, so nothing can be released without it.

- [ ] A qualified lawyer has checked the 25 articles and the Emergency Guide steps. Sheet: [review/legal_review.md](review/legal_review.md)
- [ ] The official wording and the page number are filled in for every article.
- [ ] The checked articles replace `articles_draft_UNREVIEWED.json`, and the draft is out of `pubspec.yaml`. Today it is inside every build.
- [ ] The helpline numbers 1099 and 15 are looked up once more on the official pages. Last checked on 2026-12-24: [review/helplines.md](review/helplines.md)
- [ ] A fluent Urdu reader has checked every Urdu text. Sheet: [review/urdu_review.csv](review/urdu_review.csv)
- [ ] The consent text is approved for real users, in English and in Urdu. Today's text is for development only and has no Urdu version. If its meaning changes, the version in the database changes too, and everyone is asked again.

## 2. Owner decisions

- [ ] The app's final id. `com.example.haqsathi` is a placeholder that Google Play does not accept, and the id cannot change after the first release.
- [ ] The name under the icon. It is "haqsathi" now, in small letters.
- [ ] Who keeps the signing key and its password, and where the second copy is. Without the key, updates are not possible.
- [ ] A separate Supabase project for real users, and its plan. The free plan has no automatic backups.
- [ ] How long data is kept, and what happens when someone deletes their account.
- [x] The product decisions of 24 December 2026: [decisions.md](decisions.md).
- [x] Screenshots stay possible (2026-12-24). The picture in the recent-apps view is hidden from Android 13 on.

## 3. Database

- [ ] The last run of [Database tests](../.github/workflows/database-tests.yml) on GitHub passed, for the version to be released.
- [x] The development project has every migration, up to `20261228120000_request_gaps.sql` (2026-12-28).
- [ ] Every file in `supabase/migrations/` is applied to the project for real users.
- [ ] The draft that the owner keeps outside Git is tested and applied.
- [ ] `practice_areas` is filled in the project for real users, in English and Urdu. The development project has 12 areas, but no migration adds them.
- [ ] The first administrator is set by hand, and has accepted the consent text.
- [ ] No test accounts or test cases are in the database for real users.
- [ ] Backups are on, and restoring one has been tried.

## 4. Sign-in

- [ ] Google sign-in is set up for the final app id and the signing key.
- [ ] The way back from the browser uses a verified `https` link. The `com…dev://` link works in debug builds only.
- [ ] The list of allowed return addresses in Supabase holds only that link.
- [x] No Facebook button in the first version (2026-12-28).

## 5. App

- [ ] Release builds are allowed again: `android/app/build.gradle.kts` switches them off, and `lib/app/app_bootstrap.dart` refuses to start them.
- [ ] `lib/core/config/supabase_config.dart` names the project for real users and the fingerprint of its key.
- [ ] The internet permission is in the main Android manifest. It is missing there now; only the debug and profile manifests have it.
- [ ] Ask Rights shows the checked articles. In a release build it shows none today, on purpose.
- [ ] The Listen button (FR-8) has been heard on a phone, in English and in Urdu.
- [ ] Alerts for new requests and answers: decided, and built or left out. Options: [push_plan.md](push_plan.md).
- [ ] Every "Not connected yet" is either connected or gone.
- [ ] The version number in `pubspec.yaml` is right.

## 6. Privacy and Google Play

- [ ] People can delete their account, in the app and on a web page. Google Play asks for both. Neither exists yet.
- [ ] A privacy policy is on a public web page, in both languages.
- [ ] The data safety form lists what is stored: name, email address, city, phone and emergency number, licence number, requests, reports, case details, and a lawyer's office location. It also says that openings of an article are counted, without a person.
- [ ] The location permission is explained: only for a lawyer who shares the office, never for a citizen.
- [ ] The notification permission is explained: only for hearing reminders, and it is asked for when a lawyer sets the first one.
- [ ] The store page says that the app gives information, not legal advice.

## 7. Tests on the release build

- [ ] `flutter analyze` has no issues, and `flutter test` has no failures.
- [ ] On a real phone: a citizen, a lawyer and an administrator each go through everything once.
- [ ] Two phones: a request, its acceptance, and phone sharing on and off.
- [ ] Again with no internet, with a weak signal, in Urdu, in dark mode, with large text, and on a small phone.
- [ ] A person who uses a screen reader (TalkBack) can sign in, find a right and send a request.

## 8. Release

- [ ] The commit, the version and the SHA-256 of the file are written down, and the commit has a tag.
- [ ] It goes to a small test group first, then to everyone.
- [ ] Someone checks licence applications and reports every day.
- [ ] Everyone knows how to suspend a lawyer, and how to lift a suspension.
