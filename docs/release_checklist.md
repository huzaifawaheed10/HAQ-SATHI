# Release checklist

What must happen before anyone outside the team gets HaqSathi. Work from top to bottom: the first two parts decide how the rest is done.

Written on 2026-12-23, updated on 2026-12-28 (job 12). Release builds can now be made; see [release_build.md](release_build.md).

## 1. Legal content and texts

A mistake here can harm someone in trouble with the police, so nothing can be released without it.

- [ ] A qualified lawyer has checked the 25 articles and the Emergency Guide steps. Print-ready files and a letter: [review/print/](review/print/)
- [ ] The official wording and the page number are filled in for every article.
- [ ] The checked articles are copied into `assets/content/articles_reviewed.json`. The draft file is in debug builds only; the reviewed file is empty today.
- [ ] The lawyer has checked the Emergency Guide's Urdu before release: unlike the articles, the guide ships in a release build as it is.
- [ ] The helpline numbers 1099 and 15 are looked up once more on the official pages. Last checked on 2026-12-24: [review/helplines.md](review/helplines.md)
- [ ] A fluent Urdu reader has checked every Urdu text. Sheet: [review/urdu_review.csv](review/urdu_review.csv)
- [ ] The consent text is approved for real users. The app shows the development text; the next version is drafted in English and Urdu ([review/privacy_text_v2.md](review/privacy_text_v2.md)). When it goes into the app, the version in the database changes and everyone is asked again.
- [ ] The privacy policy is approved ([review/print/](review/print/), parts 3 and 5).
- [ ] The terms of use are approved ([review/print/](review/print/), part 5). When they change, their version changes and everyone is asked again.

## 2. Owner decisions

- [x] The app's final id is `com.huzaifawaheed.haqsathi` (2026-12-28). It cannot change after the first release.
- [x] The name under the icon is "HaqSathi", with a scales icon.
- [ ] Who keeps the signing key and its password, and where the second copy is. Without the key, updates are not possible.
- [ ] A separate Supabase project for real users, and its plan. The free plan has no automatic backups.
- [x] Deleting an account, and keeping reports and admin decisions for 2 years without the name (2026-12-28).
- [x] The developer name is HaqSathi (2026-12-28).
- [ ] The contact email for the privacy policy and the web pages.
- [x] Accounts are for people aged 18 or older; anyone may read Ask Rights and the Emergency Guide (2026-12-28).
- [x] The web address is `https://huzaifawaheed10.github.io` (2026-12-28). The owner makes the repository; nothing is published yet.
- [x] The product decisions of 24 December 2026: [decisions.md](decisions.md).
- [x] Screenshots stay possible (2026-12-24). The picture in the recent-apps view is hidden from Android 13 on.

## 3. Database

- [ ] The last run of [Database tests](../.github/workflows/database-tests.yml) on GitHub passed, for the version to be released.
- [x] The development project has every migration, up to `20261231090000_account_gone_and_back.sql` (2026-12-28): account deletion, terms, reports about citizens, blocking, the daily clean-up, the security rules, the notice when somebody is gone, and recognising a suspended or blocked account that comes back.
- [ ] Every file in `supabase/migrations/` is applied to the project for real users.
- [ ] The daily tasks `haqsathi-erase-old-records` and `haqsathi-erase-old-fingerprints` are listed as active in the project for real users.
- [ ] `practice_areas` is filled in the project for real users, in English and Urdu. The development project has 12 areas, but no migration adds them.
- [ ] The first administrator is set by hand, and has accepted the consent text.
- [ ] No test accounts or test cases are in the database for real users.
- [ ] Backups are on, and restoring one has been tried. Keep them private: each holds the secret key of the sign-in fingerprints. If the data ever moves to another project, `app_private.fingerprint_key` must move with it, or nobody is recognised.

## 4. Sign-in

- [ ] Google sign-in is set up for the final app id and the signing key.
- [x] A release build uses a verified `https` link for the way back from the browser.
- [ ] That link's web address is published, with `assetlinks.json` holding the signing key's fingerprint.
- [ ] The list of allowed return addresses in Supabase holds only that link.
- [x] No Facebook button in the first version (2026-12-28).

## 5. App

- [x] Release builds are allowed. They stop without a signing key, a project for real users and a sign-in address, and refuse the development project.
- [x] Target API 36, and the internet permission in the main manifest.
- [ ] The upload key exists, with `android/key.properties` and a second copy of both.
- [ ] `supabase.production.json` is filled in.
- [ ] Ask Rights shows the checked articles. In a release build it shows none today, on purpose.
- [ ] The Listen button (FR-8) has been heard on a phone, in English and in Urdu.
- [ ] Alerts with Firebase are built. Decided on 2026-12-28, to be built after the phone checks: [push_plan.md](push_plan.md).
- [x] No "Not connected yet" is shown in a release build (2026-12-28).
- [ ] The version number in `pubspec.yaml` is right.

## 6. Privacy and Google Play

- [x] Delete my account is on every profile, and its server part is on the development project. A real deletion has not been tried yet.
- [ ] A suspended test account has been deleted and has signed up again with the same Google account: it is still suspended, with the reason. So far only the database tests show this; it is the last phone check.
- [ ] The web pages for the privacy policy, account deletion and contact are published. They are written, in [web/](web/).
- [x] The app shows that it is not a government app, with links to the official sources.
- [ ] The data safety form is filled in from [play_store/data_safety.md](play_store/data_safety.md). It lists what is stored: name, email address, city, phone and emergency number, licence number, requests, reports, case details, a lawyer's office location, and the code that stays for 2 years when a suspended or blocked account is deleted. It also says that openings of an article are counted, without a person.
- [ ] The location permission is explained: only for a lawyer who shares the office, never for a citizen.
- [ ] The notification permission is explained: only for hearing reminders, and it is asked for when a lawyer sets the first one.
- [ ] The store page is filled in. Text, icon and banner: [play_store/listing.md](play_store/listing.md). Screenshots are still to be taken.
- [ ] Content rating answered from [play_store/content_rating.md](play_store/content_rating.md).
- [ ] Two review accounts for Google: [play_store/reviewer_access.md](play_store/reviewer_access.md).
- [x] Terms of use accepted before use, reporting in both directions, blocking and unblocking, and suspension of a citizen (2026-12-28, [Google's rule](https://support.google.com/googleplay/android-developer/answer/9876937)).
- [ ] Set the target audience in Play Console to 18 and over.
- [ ] A new personal Play account needs a closed test with 12 testers for 14 days first ([Google's rule](https://support.google.com/googleplay/android-developer/answer/14151465)).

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
