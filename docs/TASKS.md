# Implementation roadmap and progress

## Remaining work

Updated 2026-12-27. Items marked done are finished and committed, with the commit named. The others have not been started, unless their text says what part is done. Sizes are rough: **small** is one screen and app code only; **medium** is app work on backend functions that already exist, or one new database function; **large** is new backend storage or rules across several screens.

### Build (not built yet)

- **Voice notes: left out of this version (owner decision, 2026-12-24).** The two lines about them are gone from New Case and Cases. A lawyer can use the microphone of the phone's keyboard in the update field.
- **New Case saving: done, committed as `466922a` (round 2).** "Save Case" now calls the existing `create_case` function through `SupabaseLawyerCaseRepository`, with the details the form collects, as a private case: it links to no request and is not shared with a client. A saved case returns to Cases, which lists it. When a save fails, the form keeps its entries and says either that the case was not saved or that the app could not confirm it; after an unconfirmed save, saving again first looks for the case in the lawyer's list, so it is not saved twice. Tested with fakes only; no case was saved on the phone, as that is a hosted write (see "Round 2" below).
- **Case updates on private cases: done, committed as `104e872` (round 3).** On a private case, "Move to next stage" and "Quick case update" now call `advance_case_stage` and `post_case_update`. Success shows only after the server confirms; otherwise the app says "Not done" or "Could not confirm", and an unconfirmed action must be checked before another try. Checked on the phone with one test case (see "Round 3" below).
  - **Shared cases: done (job 5, part 4).** A case made from an accepted request can be shared with its citizen while it is being created, and sharing can be stopped. The same actions work on private and shared cases.
  - **Reading updates back: done, committed as `2135708` (round 4).** "View updates" on a private case card, also on a closed case, lists its saved updates, newest first, each with its date (see "Round 4" below). Checked on the phone.
- **Lawyer fees: done, committed as `e28fd32`.** Earnings shows the fees the lawyer entered, "Mark Paid" works on Earnings and on case cards, and Cases lists the upcoming hearings (see "Away job" below). Tested with fakes only; no payment was recorded on the phone, as that is a hosted write.
- **Two charts on Earnings: done (job 5, part 2).** "Money by month" shows the last four months, paid and due, on "All time" only. "Cases by type" counts the cases of each type with their fees.
- **Questions asked in Ask Rights are not saved (owner decision, 2026-12-24).** "Delete question history", "Saved question" in History and the two admin figures about questions are gone. The table `question_history` stays, empty. So that part of FR-10 is not built, on purpose.
- **Hearing reminders: done (job 5, part 4; the line on Requests in job 6).** One reminder a day before a hearing, set on the phone. Requests shows "Reminder: Hearing in 2 hours" for each open case with a hearing in the next 24 hours, as FR-22 and the design ask; Cases has the "Upcoming hearings" card.
- **Notices in the app (FR-24): done (job 6).** A bell on Find a lawyer, History and Requests shows the number of new notices and opens the list. No push notifications; the list is read when a screen opens.
- **Admin content and helplines (FR-39, large): not built; plan in [admin_content_plan.md](admin_content_plan.md) (job 7).** No function edits an article summary or a helpline, so the Content tab and those parts of Reports & Content say "Not connected yet". Waiting for the owner's choice.
- **Distance sorting: replaced by city-first sorting (owner decision, 2026-12-23), done (see "Night job" below).** No GPS, no location permission and no distances. The distance filter of FR-31 and the city-centre fallback of FR-33 are therefore not built. The filter uses the city list of job 5. The old "City location preview" in it is gone, and so is its 14 MB of city data in the app (job 6).
- **Admin KPIs: done on the dev project (2026-12-24).** The app side is committed as `44f7484`. Six figures on Admin Overview (open reports, verified lawyers, verified lawyers by city, questions asked, questions this week, requests by status) come from `admin_get_overview_counts`, migration `20261223193000`, tested on GitHub and applied to the dev project (see "Database job 2" below). On the phone they show in English and in Urdu, and they match the counts taken straight from the tables. The two figures about questions are gone again, because questions are not saved. "Most searched articles" is now "Most opened articles, last 30 days" (see "Job 5" below).
- **Admin Reports: done, committed as `fb85b16` (round 3).** Reports & Content loads the real reports, and Dismiss and Suspend Lawyer call `admin_resolve_report`, each with a reason of 1 to 1000 characters and a confirmation. On the phone, one test report was opened and dismissed (see "Round 3" below). Suspend Lawyer is tested with fakes only (see "Reports with data" under Check).
- **Reinstate a suspended lawyer: done (job 5, part 4).** The suspended lawyers are listed under the licence applications, each with "Reinstate". Tested with fakes only: trying it for real would need a real suspension.
- **Phone sharing on an accepted request: done on the dev project and checked on the phone (2026-12-24).** The server part is migration `20261223193100`, tested on GitHub and applied to the dev project (see "Database job 2" below). On the phone it started off on both sides, and each person could switch their own number on and off (see "Job 3" below). Still missing: a tap-to-call button (FR-18).

### Fix

- **Licence count plural: done, committed as `9aaceae`.** "1 application pending" and "N applications pending", from the ARB files in English and Urdu. Tests and the phone check are done (see "Small text fixes" below).
- **Cases tab spacing: done, committed as `a488de0`.** A 12 px gap between each block and between case cards. Tests and the phone check are done (same entry).
- **Requests tab card spacing: done, committed as `f021479`.** Request cards are 12 px apart, the same gap as the Cases tab, and the "Verified Advocate" card has a 12 px gap below it, so it no longer touches "No requests yet". Two widget tests fail without the change and pass with it (see "Requests tab spacing, offline and retry tests" below). In the phone test the gap below "Verified Advocate" measured 12 dp; the gap between request cards was not checked there, as the lawyer test account has no requests.
- **Emergency guide contact error has no "Try again" button: done, committed as `f9f6e13` (round 2).** The error now has a "Try again" button that loads the saved contact again; a widget test taps it.
- **History's retry button says "Retry": done, committed as `2d70742` (round 2).** It now uses the shared `retry` string, "Try again" (Urdu "دوبارہ کوشش کریں", as before), and its widget test taps "Try again". The lawyer Requests and Cases screen (`lawyer_work_screen.dart`) had the same label; it says "Try again" since `87cba3c` (round 3).
- **Urdu account header on Profile & Settings: done, committed as `06e8a07`.** In Urdu, "شہری" no longer runs into "گوگل کے ذریعے سائن ان" under it; English is unchanged. Tested and re-checked on the phone (see "Phone-test fixes" below).
- **Screens jumping to home on a session refresh: done, committed as `06e8a07`.** Supabase's hourly token refresh sent the open screen to the start screen and then home; it was seen as the Profile & Settings theme-switch failure, but the theme was not the cause. The screen in use now stays (same entry).
- **New Case Back closing the app: done, committed as `ce4cab4`.** New Case opens over Cases, so Back returns there. With any entry, Back and Cancel ask "Discard this case?" first (same entry).
- **New Case bottom tabs leave without asking: done, committed as `89720bf` (round 2).** With any entry, a tab tap asks "Discard this case?", the same dialog as Back; only Discard opens the tab. An empty form leaves at once. Checked on the phone: Keep editing stays with the entries, and Discard opens the tab.
- **New Case keyboard opens again after the pickers: done, committed as `66a3098` (round 2).** The text field now loses focus before the date or time picker opens, so nothing is refocused when the picker closes. The "Remind me" menu does not bring the keyboard back (a widget test checks it), so it was not changed. Checked on the phone: the keyboard stays closed after the date picker, the time picker and the menu.
- **Requests "Verified Advocate" card arrives late on a fresh start: done, committed as `66a3098` (round 2).** The Requests list now waits behind the progress bar until the profile behind the card has loaded or failed, so the two appear together; if the profile fails, the list shows without the card. The cost: a slow profile load now delays the list too. Checked on the phone: on a cold start, the card and the list appear in the same frame.
- **Tab tap lost after reopening the app (size not known): checked in round 2, not changed.** A tap on the lawyer Profile tab about 4 s after the app was reopened left the screen on Requests; a second tap a few seconds later opened Profile. In round 2, after a cold start of the debug build, Profile taps 17.7 to 19.1 s after launch were lost 3 times out of 3 while Requests showed its progress bar, and no redirect followed. A tap at 26.4 s, and a tap during the same progress bar with the app already running, both opened Profile. So the loss is tied to the debug build's slow cold start, not to the Requests loading or the router; the exact cause was not found. A release build cannot be checked yet, because non-debug builds are switched off. Details: `build/logs/round2_2026-12-23.md`.
- **Admin "Recent activity" shows the raw action name: done, committed as `66a3098` (round 2).** The six actions the server writes now read as short sentences in English and Urdu, in the design's style ("Approved a lawyer application", "Dismissed a report"); an action not in the list keeps its raw name. The Urdu needs review. Also fixed: the list's two Urdu messages (error and empty) were stored as unreadable text and now read as listed in the Screen 8 entry. On the phone, "Approved a lawyer application" shows in place of the raw name; the dev data has no rows for the other five actions.
- **Admin "Overview" segment label smaller in portrait: done, committed as `66a3098` (round 2).** Every label is now laid out as wide as the widest one, so on a narrow screen all four shrink by the same amount and keep one text size. On the phone the four labels' capitals now measure 17 px each; before, they measured 18 to 21 px, with Overview smallest.
- **Requests filter labels uneven: done, committed as `87cba3c` (round 3).** New, Accepted and Declined each shrank on their own, so their text sizes differed in English on a narrow phone. They now shrink together, as the Admin tabs do. A widget test covers both languages. On the phone, in English, the three labels have one size (seen with one request, 2026-12-24).
- **Admin Overview's Reports tab said "The reports service is not connected yet.": done, committed as `fb85b16` (round 3).** It now says "See reports from citizens. You can dismiss a report or suspend the lawyer.", in English and Urdu (the Urdu needs review). The "Open reports" figure on the Overview tab is counted by the server since 2026-12-24 (see "Admin KPIs"). A widget test covers both languages, and the English text was checked on the phone.
- **Hearing date in Urdu: done, committed as `104e872` (round 3).** On a case card in Urdu, the English date after "سماعت:" was split: the day number was drawn on the other side of the month. The date now keeps its own reading direction and stays in one piece; English is unchanged. A widget test measures where each part of the date is drawn. Not seen on the phone in Urdu.
- **Recent activity cards touch: done, committed as `2976570`.** The cards on Admin Overview and Reports & Content now have a gap. A test covers it.
- **Urdu line height and reading order: done, committed as `2976570` and `2cf9578`.** Urdu lines had the English height, so letters ran into the next line and into borders. Numbers, dates and English sentences next to Urdu were drawn back to front, among them the emergency contact number. See "Away job" below.
- **Buttons with a label on two lines: done, committed as `75b57d6`.** The label filled the button from edge to edge, as in "Approve and publish profile". Buttons now keep 6 dp above and below it.
- **No practice areas to choose: done on the dev project (2026-12-23).** The owner's list of 12 areas is in `practice_areas`, so lawyers can choose them and Find a lawyer shows the category chips (see "Database job" below). "Rights" was renamed "Constitutional and human rights" on 2026-12-24. No migration adds them, so another project, such as one for the release, needs them again.
- **Category chips ran from Z to A: done, committed as `e32ab3a`.** They now run from A to Z by their English name, and in Urdu in the same order. The same holds for the filter sheet and the lawyer's profile editor. The cause: this SDK sorts downwards unless it is told `ascending: true`.
- **A lawyer's own card on Requests listed every practice area: done, committed as `e32ab3a`.** It now lists only the areas the lawyer has chosen, and none if none are chosen. Seen on the phone with one chosen area (2026-12-24).
- **The date picker's headline was cut off in Urdu on days with a long name: done, committed as `9256356`.** It is smaller now, 21 sp in Urdu and 24 sp in English. Every date fits at 360 dp, also with the phone held sideways and at the largest text size that Material gives this line. English was cut off too, on three dates and with the phone held sideways. The tests open the pickers of New Case on a fixed date now, a Thursday in August, which is the longest in Urdu; before, six of them failed on some days. Four new tests lay out every date.
- **"Changes saved." could be out of sight on the lawyer's profile: done, committed as `490fe7f`.** The message stood at the very end of the page, and the card at the top could grow and push it off the screen. It now stands under the save button, the page scrolls to it, and a screen reader says it. Tests on a phone-sized screen failed before the fix. Not checked on the phone yet.
- **An accepted request's card for screen readers: done, committed as `490fe7f`.** The phone number line was read before the request itself. Now the parts are read in the order of the screen, on the lawyer's and on the citizen's card. Tests on both screens failed before the fix. Not yet tried with TalkBack.
- **Draft legal content in every build: release blocker, not started.** `assets/content/articles_draft_UNREVIEWED.json` is bundled in every build, against AGENTS.md's rule that only approved legal content is bundled. The app reads it in debug builds only, but the file is inside every APK. It must be removed or gated before release.
- **A cancelled or ended request on the lawyer's Requests: done (job 6).** The third list is called "Closed" now. It has the declined and the cancelled requests, each with its status.
- **A second report about the same lawyer: done (job 6).** The form stays locked while the administrator has the first report open, and opens again once that is closed.

### Check (still open)

- **The "Away job" and "Night job" changes on the phone: mostly done** on 2026-12-23 (see "Night job" below). Still to look at: no internet, "Lawyers in … appear first." with a city in the profile, and in Urdu the emergency contact number, the time picker and Settings. The date picker in Urdu is done (2026-12-25).
- **Database tests: done, they run on GitHub's machines since 2026-12-24.** The two drafts are migrations now, and all 294 tests passed (see "Database job 2" below); there are 329 since the name migration. The older `concurrency_*` scripts in `supabase/tests/` are run by hand and are not part of it.
- **Rejected application:** the status screen's rejected state and its "Reviewed" date. Needs a rejected application in the dev project, a hosted write for the owner to approve. Rejecting the owner's own pending application keeps that account a citizen; approving it would make it a lawyer.
- **Plural for 2 or more:** the Licenses tab with two or more pending applications. Needs a second pending application (another test account submitting one, a hosted write).
- **Case cards: done.** Saving a private case, its card, one update and one stage move work on the phone (round 3, and again on 2026-12-25). With several cases there, the gap between two cards measures 24 px on the phone, which is the planned 12 dp.
- **Reports with data: checked on the phone with one test report,** except Suspend Lawyer. The report card, the report sheet and Dismiss work (see "Round 3" below). Suspend would really suspend the reported test lawyer, with no button to undo it (see "Reinstate a suspended lawyer" above).
- **Urdu:** the changed screens and the status screen in Urdu ("1 درخواست زیرِ جائزہ", the Cases tab right to left). The language is a setting stored on the phone; switch it back afterwards.
- **Offline: widget tests done; phone check not done.** Widget tests cover the offline banner, Ask Rights with the bundled articles (list and search), the Emergency guide when the saved contact cannot be loaded, and the error and retry states of Find a lawyer, History and Ask Rights (see "Requests tab spacing, offline and retry tests" below). The app has not been run on the phone with no connection: turning the network off would drop the wireless debugging connection.
- **Older Android:** Android 7 to 10 (API 24–29), which the build supports (minSdk 24), including the location listener used before Android 11. No such phone is connected, and no emulator image is installed.
- **Urdu copy review:** not done; reviewed Urdu is a release gate. No review of the app's Urdu is recorded. All 251 Urdu strings added since the screen-by-screen rebuild are now listed as unreviewed: 63 in the slice notes and 188 in "Unreviewed Urdu: strings not listed before" below. The phone-test fixes added 3 more, round 2 added 8, round 3 added 51 and round 4 added 4, listed in their entries. Round 2 also removed 2 New Case messages and round 3 removed 5 report messages that are no longer used. The lawyer fees part added 8 and removed 4 from Earnings. The texts of the night job are listed in its entry. **For the reviewer:** `docs/review/urdu_review.csv` lists all Urdu texts of the app once each, with their screens, the English and empty columns for the answer.
- **Legal review of the rights text:** needed before release. The Ask Rights articles and their English and Urdu summaries are unreviewed drafts, and so are the Emergency guide steps, which carry the same draft label. **For the reviewer:** `docs/review/legal_review.md` holds the 12 articles and the 7 Emergency Guide lines, each with room for a note. The official wording and the page number are empty in all 12 drafts.
- **Live checks with several accounts:** partly done. On 2026-12-24 a citizen's request reached the lawyer, and the lawyer's answer and phone number reached the citizen, with the two accounts signed in one after the other on one phone (see "Job 3" below). On 2026-12-25 a shared case, its update and the end of sharing reached the citizen in the same way (see "Job 5" below). Still open: two people signed in at the same time, and admin actions seen by a citizen (for example, an approval or rejection reaching the applicant). These need hosted writes and a second device or session.
- **Engine crash seen once:** the phone's crash log holds one app crash, at 2026-12-22 16:34:57, from an earlier debug install: a segmentation fault (SIGSEGV) in the Flutter engine's raster thread (`libflutter.so`, 32-bit ARM). What the app was doing then is not known. The round 2 and round 3 installs have had no crash, including the real-data test; watch for it in later phone checks.

## Discovery design review (2026-12-20)

- Reviewed the sole `design/` file. Frames 09, 14, 15 and 17 govern the
  results, discovery, filters and portfolio. Added reference-colored rounded
  initials and mint badges to the existing directory cards and portfolio.
  Fixed direction of lawyer-provided biography, education and case highlights
  for mixed English/Urdu display. The English-in-Urdu regression test passes.
- `flutter analyze --no-pub` passed and the complete suite passed 153 tests.
  A separate offline fake-backed Android APK was rebuilt and installed. On the
  phone, the English directory cards and portfolio and the Urdu dark portfolio
  were inspected. A rebuilt Urdu dark portfolio showed English biography
  punctuation in the correct order. Screenshots are in the ignored
  `local-evidence/device-review-2026-12/simulated-discovery/` directory.
- Visual alignment is incomplete. The existing inline filters differ from the
  Screen 15 sheet, the Citizen bottom navigation is not implemented, and the
  reference fonts are not bundled. Portfolio sections and metrics remain laid
  out differently from Screen 17. The current session did not complete the
  requested physical review of paging, filter controls and directory Urdu/dark
  states. Earlier offline English name search and category-empty checks remain
  recorded below. No live Data API or hosted write was performed in this review.
- Distance and ranking rules, phone-sharing withdrawal discoverability and live
  multi-account verification remain open.

## Stage E portfolio checkpoint recovery (2026-12-20)

- The existing uncommitted source includes the next read-only portfolio
  increment. A Citizen can open a listed lawyer's public profile from the
  directory, including available public biography, education, practice areas,
  courts, languages, office details and explicitly shared office-pin directions.
  Existing RLS remains authoritative. Missing and failed profile loads have
  distinct retry/unavailable behavior. `url_launcher` 6.3.3 was already present
  transitively and is now declared directly for map handoff.
- Fresh `flutter analyze --no-pub` reported no issues and the complete Flutter
  suite passed 152 tests. The discovery tests include loopback SDK responses,
  unavailable profiles, consented office pins and a fake map-handler failure.
  `git diff --check` passed with line-ending notices and all four migration
  hashes matched. No application source changes were needed in this recovery.
- Earlier read-only requests to the isolated development public Data API returned
  HTTP 200 and zero rows for active categories, directory and portfolio shapes.
  This does not verify populated results or authenticated isolation. Earlier
  separate-package offline phone observations covered English search, a name
  match and a category-filtered empty result. The current session found no ADB
  devices, so the remaining physical review of filters, paging, Urdu/dark,
  error/retry and portfolio is blocked pending reconnection. Existing ignored
  evidence is under `local-evidence/device-review-2026-12/simulated-discovery/`.
- Distance and top-lawyer ranking still need approved rules. Consultation phone
  withdrawal discoverability and live multi-account verification remain open.

## Administrator review assessment and Stage E discovery (2026-12-20)

- [x] Reviewed FR-27 and the supported portion of FR-38 against Screen 12,
  `admin_get_lawyer_applications` and `review_lawyer_application`. The pending
  queue, explicit approval and rejection reason, client eligibility guard and
  applicant resubmission are implemented. Recorded evidence consists of the
  latest 139-test Flutter checkpoint, offline synthetic device review and
  35 passing rollback-wrapped D2 database assertions with simulated identities.
  Real administrator/applicant authentication, Data API queue and decisions,
  real cross-account isolation and post-decision app routing remain unverified.
  Screen 12's education/enrolment, specialty, courts, scans and independent
  bar-council verification evidence are absent from the pending queue contract.
  The full FR-38 checklist and recent decisions view remain incomplete. Review
  is against current pending state and matching submitted license; the decision
  RPC has no expected submission revision for an independently corrected
  application that reuses its license. Cross-admin stale-decision semantics
  need separate contract review before claiming concurrency coverage.
- [x] Started Stage E with read-only lawyer discovery (FR-15/30 and the city,
  category and fee portions of FR-31). An eligible Citizen can navigate from
  the account screen to Find a lawyer, search by name and chosen city, filter
  by server-supplied active categories and maximum fee, reset filters and page
  results. The Supabase adapter requests only public columns and relationships,
  explicitly filters listed/available profiles and excludes the viewer's own
  draft; the existing RLS determines verified, active, consented visibility.
  No private credentials or contacts are requested. The UI renders public
  city, experience, fee in PKR, pro-bono flag, categories and languages, with
  bilingual loading/empty/error/retry states and account-scoped query providers.
  Nine focused tests passed, including actual SDK requests against loopback
  HTTP fixtures, paging, fee parsing, role guard, late response and Urdu dark
  narrow layout. No hosted directory request, seed or write was performed.
- [x] `flutter gen-l10n` completed, `flutter analyze --no-pub` reported zero
  issues, the complete Flutter suite passed 148 tests, and the development debug
  APK built. All four migration hashes matched and `git diff --check` passed
  with Windows line-ending notices. New directory device and live Data API
  checks have not been performed; the development APK was not installed.
- Remaining Stage E work includes profile/portfolio actions, additional
  filters and location sorting. City search works without location permission;
  an approved city-centre source and location integration are needed for actual
  distance. Top-lawyer ranking has no approved metric, ratings are deferred,
  and the initial development migrations seed no categories or lawyers. The
  consultation and phone withdrawal workflow is gated by the documented
  restricted-state request-ID discoverability gap. A narrow privacy-only
  listing contract requires separate review before a complete withdrawal UI.

## Administrator physical-device review (2026-12-20)

- [x] Full Flutter suite after the explicit-approval test addition passed all
  139 tests. Built and installed an isolated fake-backed Android review app
  from `build/admin_synthetic_project/`, package
  `com.huzaifawaheed.haqsathi.adminreview`. The APK manifest verified no
  Internet permission or OAuth VIEW callback. Its entry point uses fake Auth,
  account and admin repositories and does not initialize Supabase. The actual
  development installation and account data were left intact.
- [x] On Android 23129RN51X, inspected the queue with three synthetic applicants,
  English light and Urdu RTL/dark, scrolling to the final applicant, approval
  confirmation and a fake approval removing the selected item. The rejection
  dialog disabled confirmation when empty and enabled it after synthetic text
  entry, with the keyboard visible and the character counter readable. Urdu
  approval/rejection dialogs, simulated loading, generic load failure and
  successful retry were observed. Only fake in-memory decisions were made.
- [x] Corrected the admin city label from first-person "My city" to "City"
  (also localized in Urdu), and used theme error colors for rejection actions
  to match Screen 12's visual treatment. Localized label regression assertions
  were added to existing widget tests. `flutter gen-l10n`, analysis (zero
  issues) and the full suite (139 passing) succeeded after the fixes. Rebuilt
  and installed the offline review APK and confirmed the corrected queue in
  English light and Urdu dark, including the red rejection dialog and a fake
  rejection which removed only the selected applicant. Screenshots are in
  ignored `local-evidence/device-review-2026-12/simulated-admin/`.
- Screen 12's card structure and approval/rejection hierarchy are preserved
  in the queue with confirmation dialogs. Education/enrolment details,
  specialty, court matches, document scans and independent bar-list verification
  evidence are unavailable in the pending RPC. Recent decisions could use
  other existing status filters but are outside this increment; no fake
  history or verification checklist is displayed. The demo shell exposes
  review-only reset, error and theme controls; real navigation is widget-tested.
- Live administrator/applicant login, Data API decisions, resulting account
  transitions and multi-account isolation remain unverified. No hosted data
  was changed. All four migration hashes matched and `git diff --check` passed
  with Windows line-ending notices.

## Administrator lawyer application review — FR-27 (2026-12-20)

- [x] Owner accepted D2 for continued development with its live end-to-end
  limitations, and approved this administrator increment. Added a guarded
  administrator queue using `admin_get_lawyer_applications('pending')` and
  explicit approval or rejection using `review_lawyer_application`. Applicant
  details use only fields returned by the contract. Approval asks the admin to
  confirm independent license verification; rejection requires a reason.
- [x] Added Riverpod session/account isolation, duplicate-action protection,
  uncertainty handling that requires a queue refresh, retry, bilingual UI and
  responsive RTL/dark widget coverage. No client role assignment was added.
  `flutter gen-l10n` completed; `flutter analyze --no-pub` reported no issues;
  the complete Flutter suite passed 138 tests. The four migration hashes match
  the established baseline and `git diff --check` passed with line-ending
  warnings. No hosted data was written for this increment.
- [x] The development debug APK built successfully. After the full-suite run,
  an additional explicit-approval confirmation widget test was added; the
  focused administrator suite then passed 9 tests. The full-suite result remains
  138 tests at its earlier checkpoint; it was not rerun after that test-only edit.
- Live administrator/applicant Data API and device workflows remain untested;
  SQL contract verification used simulated claims. The reference's document
  scan, education, specialty and verification checklist are not supported by
  this queue contract and are not presented as verified. No admin document upload,
  report moderation or other admin feature was implemented.

## D2 focused database transaction (2026-12-20)

- [x] On the isolated development project, ran
  `supabase/tests/d2_application_rollback_test.sql` with synthetic transaction-
  local Auth identities and JWT subjects. The final psql run exited 0 and
  reported 35 of 35 pgTAP assertions passing, zero failures. It covered consent,
  submission, duplicate denial, role protection, cross-account profile read and
  update isolation, private-table grants, review authorization, rejection,
  correction, resubmission, matching approval, notification and audit counts.
- [x] Independent read-only snapshots before and after the final run matched
  for all 22 application tables and auth.users, including counts and row
  fingerprints. The consent-function fingerprint remained
  `a721bc9eb13339e3c7e3db8c2fc81a7e`. No persistent test fixtures or cleanup
  were needed. The existing account rows remained unchanged in that comparison.
- This SQL transaction simulated identity claims; it did not test Google
  sign-in, real JWT validation, the Data API, phone UI or concurrency. Those
  live paths remain separate verification work. A prior 33-assertion run also
  passed and was independently compared before adding two isolation assertions.

## D2 database-only testing investigation (2026-12-20)

- Reviewed the existing rollback-wrapped 212-assertion pgTAP harness. Synthetic
  Auth rows and transaction-local authenticated role/JWT subjects can exercise
  D2 database rules without Google accounts. The prior 212-pass result is
  historical. Read-only checks confirmed pgTAP installed, historical fixture
  IDs unused and one existing Auth user. A focused D2-only harness is proposed
  because the broad suite assumes its former baseline and temporarily replaces
  the consent function. No new database test or hosted fixture was run.
- Local `flutter test --no-pub test/features/lawyer_application` passed all
  16 fake-backed unit and widget tests during this investigation.
- The alternative cannot validate Google sign-in, actual JWT verification,
  Data API behavior, the phone UI or concurrency. Confirmed rollback should
  leave no fixtures; any persistent cleanup still requires explicit approval.

## D2 live-test preflight (2026-12-20)

- The owner authorized isolated synthetic identity provisioning and planned
  applicant, administrator and isolation test writes; cleanup remains subject
  to a separate exact-inventory approval. A read-only development connection
  verified the intended tenant and TLS 1.3. Its inventory returned one Auth
  user, one Citizen role, one consent receipt, zero lawyer credential rows,
  zero lawyer public profiles, zero application audit rows and zero
  notifications. The existing account was not changed.
- Four expected migration versions are recorded. Authenticated execute grants
  exist for the submission and review RPCs, while direct authenticated role
  updates are denied. These are grant and inventory checks, not live workflow
  or multi-account isolation tests.
- The plan requires three distinct owner-controlled synthetic Google identities;
  their availability and provider eligibility are not established. No new
  accounts, fixtures or hosted test writes were created. Applicant/admin and
  cross-account live tests remain blocked pending suitable identities and their
  safe authentication. No cleanup is needed for this preflight.

## D2 development-device update and live-test preparation (2026-12-20)

- [x] Built the current development debug APK with the two D2 presentation
  fixes. Compared its package and signing certificate against the APK pulled
  from the phone; both matched. `adb install -r` succeeded without clearing
  app data. The launched app displayed My Profile, Lawyer application and
  Sign out, confirming that the existing signed-in session was available.
  No lawyer application was submitted. The pending/rejected states were not
  newly exercised against the hosted account.
- [x] Prepared [the isolated live-test proposal](D2_LIVE_TEST_PLAN.md),
  including synthetic identities, admin bootstrap, rejection/resubmission,
  approval, isolation, dependency inventory and separately authorized cleanup.
  No new account or hosted fixture was created. Live multi-account testing,
  administrator operations and cleanup remain unexecuted and require approval.
- The most recent complete suite and analyzer results remain those recorded
  below: 130 tests passed and no analyzer issues after the presentation fixes.
  They were not rerun for this APK update, which changed no application source.

## Stage D2 — Lawyer Application and Verification Status (2026-12-20)

- [x] Reviewed pending and rejected applicant screens on Android 23129RN51X
  using an isolated synthetic build under `build/d2_synthetic_project/` and
  separate package `com.huzaifawaheed.haqsathi.review`. Its APK has no
  Internet permission, no development OAuth callback and no Supabase
  initialization. Authentication, account status and applications use fakes;
  submission is disabled by the fake repository. Reviewed pending and
  rejected states in English light and Urdu RTL/dark, including the synthetic
  rejection reason and correction fields. Demo controls are review-only.
  Screenshots are in ignored `local-evidence/device-review-2026-12/simulated-d2/`.
- [x] Fixed two D2 presentation issues exposed during this review. Pending
  status now shows Citizen status instead of asking for another submission;
  rejection reasons use their own text direction for readable mixed-language
  punctuation. Widget regressions cover both. The initial navigation step in
  one new test failed due to an incorrect back-button finder and was corrected.
  The complete Flutter suite passed **130 tests** after the fixes, analyzer
  reported no issues, and `git diff --check` passed with line-ending notices.
  All four migration hashes matched the baseline. The isolated APK was rebuilt
  and the corrected pending and rejected Urdu dark screens were inspected.
  The existing development app remains installed with its locally stored
  session; the new presentation fixes were installed only in the synthetic
  review app. No hosted data was changed. Live applicant submission,
  administrator decisions and multi-account isolation remain unverified.

- [x] Fixed applicant-form validation display without changing validation
  rules. Error text wraps, field edits revalidate, and visible errors update
  after language changes. `flutter analyze --no-pub` reported no issues and
  32 focused application/entry tests passed, including a narrow, large-text
  widget regression covering wrapping, correction and English/Urdu switches.
  The debug APK built and installed with a matching package/signing certificate
  using `adb install -r`. On the phone, the existing session resumed, English
  errors wrapped, a synthetic correction cleared its error, and the remaining
  error switched Urdu/English immediately. Urdu RTL in dark mode was inspected.
  English and light mode were restored, the synthetic input was discarded, and
  both fields reopened empty. No application was submitted or hosted data
  changed. Pending/rejected states remain untested on the phone.

- [~] Physical form review on the existing signed-in Android account: English
  form, keyboard, scrolling, and required-field validation were observed.
  An empty submit attempt displayed validation and did not call the submit
  RPC. A temporary synthetic license value was entered and discarded by
  leaving the form. Urdu RTL and dark mode were visually inspected; English
  and light mode were restored and reopening showed both fields empty.
  At that earlier checkpoint validation guidance was truncated, an error
  remained visible after the field was corrected until revalidation, and a
  prior English error remained English when switching to Urdu. The later fix
  and phone recheck are recorded above. The existing
  demo does not provide isolated D2 pending/rejected states; those remain
  untested on the phone. No application or hosted data was submitted.

- [x] Investigated the phone load failure using a read-only request against the
  isolated development project. The account's application RPC returned no rows.
  Its singular POST response was HTTP 406/PGRST116 with zero-row wording that the
  installed PostgREST SDK's `maybeSingle()` did not recognize. A bounded GET
  returned HTTP 200 and an empty JSON list. The adapter now checks the list
  length explicitly and fails closed for multiple or malformed rows. The
  compact applicant header removes the title truncation seen on the phone.
  `flutter analyze --no-pub` passed and 31 focused tests passed, including
  synthetic SDK regression cases for empty, single, multiple and malformed
  results. The debug APK built and was installed with matching signing
  certificate using `adb install -r`. The session resumed and the phone showed
  the full title and the two empty application fields. No application was
  submitted and no hosted data was changed. Pending/rejected device testing
  and live multi-account isolation remain unverified.

- [~] Physical Android review on wireless 23129RN51X: the D2 debug APK matched
  the installed package and signing certificate, and `adb install -r` reported
  success. The existing signed-in session resumed. Opening Lawyer application
  displayed the generic load-error state; a single retry returned the same
  error. The cause remains unverified. The error, retry, back and sign-out
  controls were visible; the title was truncated in the phone header. The
  earlier entry demo has no isolated D2 pending/rejected configuration. The
  application form, keyboard, validation, pending and rejected states were not
  exercised on the phone. No application was submitted and no test account or
  hosted record was created or modified. The private screenshot is under the
  ignored local device evidence directory. Resolve the load error before
  claiming D2 device acceptance.

- [~] Owner approved D2 and approved use of existing entry/profile components
  because the reference has no applicant form or rejection screen. Implemented
  the guarded Citizen application route, explicit license/council submission,
  pending and rejected states, rejection reason and explicit credential
  correction/resubmission. The applicant stays a Citizen until administrator
  approval. No admin review, document upload, migration or hosted write was
  performed. A failed submission requires status refresh before retry because
  its outcome may be uncertain.
- [x] `flutter gen-l10n` completed. `flutter analyze --no-pub` reported no
  issues. `flutter test --no-pub --dart-define-from-file=supabase.local.json
  --reporter expanded` passed 125 tests, including fake-backed submission,
  duplicate prevention, uncertain outcomes, status refresh, stale responses,
  rejection, retry and Urdu RTL/dark layout. These tests do not establish live
  RPC behavior. At that checkpoint device review had not run; the subsequent
  phone result is recorded above. Live multi-account isolation remains untested.
- [x] `flutter build apk --debug --no-pub --dart-define-from-file=supabase.local.json`
  completed successfully. The APK was not installed or launched for D2.

## Stage D1 — Citizen Profile and Private Contacts (2026-12-20)

- [x] Owner-approved live private-contact save and restoration on the existing
  isolated development account. Read-only preflight confirmed one eligible
  Google Citizen, both contact values NULL, name and city NULL, no accepted
  phone-sharing requests and zero application audit events. Two synthetic
  numbers were saved through the Android profile and confirmed by independent
  read-only database verification and reopening. Both were cleared, saved and
  independently confirmed NULL, with name and city still NULL. Both saves
  reported success, application audit count remained zero and the contact
  updated_at timestamp changed. Reopening showed empty fields and disabled save.
  Live cross-account isolation remains unverified.

- [x] Owner-approved live City save and restoration on the existing isolated
  development account. A read-only baseline confirmed a sole Google user,
  active Citizen with current consent and SQL NULL city. On the Android app,
  `D1 Test City` was saved, independently confirmed by a read-only database
  query and displayed after reopening. The city was cleared and saved, then
  independently confirmed NULL and empty after reopening. Both app saves
  reported success. The other three profile fields remained empty on screen;
  no contacts were edited. Profile timestamps changed. At that checkpoint,
  contact saving was unverified; the subsequent entry above records its
  successful save and restoration. Cross-account live testing remains unverified.

- [~] Physical Android review on the existing signed-in development session:
  My Profile opened in English light mode. Scrolling exposed the lower controls.
  The phone keyboard opened and a temporary two-digit phone value produced the
  expected validation message. The input was cleared without saving. Urdu RTL,
  dark mode and system font scale 1.3 were inspected on the phone; scrolling
  reached the save and sign-out controls. The original English, light mode and
  font scale 1.0 were restored, and the reopened profile showed its original
  empty fields and disabled save. Captures are in the ignored private device
  evidence folder. At that checkpoint, real profile save was unverified. The
  later entries above record the approved saves. Other validation cases, wider
  device sizes and full accessibility testing remain unverified. No hosted
  writes or new OAuth attempts were performed during the visual review.

- [x] Owner approved local implementation of the profile portion of FR-3 and
  FR-35. **My Profile** opens Screen 16 from the signed-in account screen.
  Eligible Citizens can view, edit and clear their name, city, phone and
  emergency number. The screen uses English and Urdu, RTL layout, light and
  dark themes, validation, loading, save feedback, explicit retry and sign-out.
- [x] Added `lib/features/profile/`, integrated `lib/app/router/` and
  `lib/features/account/presentation/account_screen.dart`, and updated the
  ARBs and generated files under `lib/l10n/`. The owner-filtered `profiles`
  update and private contact RPCs are separate operations. The app reports
  partial saves, blocks duplicate submissions and drops stale account results.
  No new storage, dependency, migration or RPC was introduced.
- [x] Added `test/features/profile/` and `test/support/profile_fakes.dart`.
  `flutter pub get --offline --enforce-lockfile`, `flutter gen-l10n` and
  `dart format` on the changed Dart files completed. `flutter analyze --no-pub`
  reported no issues. `flutter test --no-pub --dart-define-from-file=supabase.local.json --reporter expanded`
  exited 0 with **114 tests passed** (83 existing and 31 new). Fakes cover
  switching accounts, consent loss, sign-out during save, stale responses,
  partial failure and retries. The installed SDK used only a synthetic
  loopback server for profile request tests. A first pass exposed a null
  request body for the no-argument read. Sending an explicit empty parameter
  map fixed it. No hosted data or provider configuration was changed.
- [x] `flutter build apk --debug --no-pub --dart-define-from-file=supabase.local.json`
  exited 0 and produced `build/app/outputs/flutter-apk/app-debug.apk`.
  `aapt dump badging` confirmed `com.huzaifawaheed.haqsathi.dev`. The ignored
  configuration matched the isolated URL and key pin. `git diff --check`
  passed with Windows line-ending notices. The four migration SHA-256 values
  matched the recorded baseline.
- [x] `flutter test --no-pub --reporter expanded build/d1_review/capture_test.dart`
  passed separately. Inspected synthetic English light and Urdu dark renders
  in the ignored `build/d1_review/` folder, including 320 × 640 at 1.6× text
  size and scrolling. The test renderer used a substitute font. The Flutter
  debug banner overlaps the corner of the badge in the simulated captures.
- [~] Historical pre-device checkpoint: at this point physical Android and
  hosted profile read/write verification had not yet run. The later D1 entries
  above record the completed phone review and City/contact save and restoration.
  Live cross-account isolation and the OAuth duplicate-launch scenario remain
  unverified. The owner has since approved the applicant increment, Stage D2.

## Latest Google OAuth development checkpoint

- Authentication follow-up: Codex observed the Android app's signed-in
  workspace-placeholder screen; Chrome activity was present, but the old
  browser flow's state was not established. No live OAuth was initiated.
  `flutter test --no-pub test/features/auth/authentication_controller_test.dart`
  passed all 26 tests, including the fake-repository duplicate-launch check;
  `flutter analyze --no-pub` found no issues. No reproducible authentication
  code defect was established. Live duplicate-attempt prevention remains
  untested and the earlier connection-refused error remains unexplained.
- Targeted verification: `flutter test
  test/features/auth/authentication_controller_test.dart` exited 0 with all 26
  tests passing, including the fake-repository duplicate-launch test. Live
  duplicate-attempt prevention on the phone remains untested.
- Latest reported device state: HaqSathi is foregrounded and displays the
  signed-in workspace placeholder. Chrome has activity, but that does not
  establish whether the original Google page remains open. Live duplicate-
  attempt prevention remains untested. Source inspection found a controller
  guard and an existing fake-repository duplicate-launch test; neither was
  rerun for this documentation checkpoint.
- Duplicate-attempt test: Codex independently observed signed-out entry after
  normal sign-out and one Google tap opening Chrome. The foreground state then
  changed before the app could be inspected; testing stopped. No second tap was
  performed, so duplicate-attempt prevention remains unverified. The Google
  flow may still be open; do not assume browser closure.
- Google retry: the owner reports completing the existing Google flow and
  seeing the signed-in workspace-placeholder screen. This is an owner-observed
  app result, not an independent server verification for that retry.
- Google retry continuation: after the owner-reported browser closure and
  acknowledgement, Codex independently observed the signed-out entry screen,
  started one Google attempt, observed Chrome foreground and then the app's
  provider-waiting screen. Account selection and return are pending the owner;
  the retry has not passed. No second attempt was started; duplicate-attempt
  behavior remains untested. The previous browser error remains unexplained.
- The owner reports closing the Google sign-in page and acknowledging it in
  HaqSathi; the app returned to the Sign in / Create account screen. Codex
  independently observed that entry screen afterward. This resolves the observed
  stuck-warning checkpoint but does not establish why it appeared previously.
- Retry precheck: the owner reported closing the Google page and tapping the
  browser-closed acknowledgement. A subsequent Android screenshot still
  showed the cleared-choice/browser warning and the same acknowledgement
  button. A read-only development check showed an active Citizen with current
  consent, zero Auth sessions and zero lawyer applications; profile, contact
  and consent row counts remained one each. The reason the displayed state did
  not advance is unknown. Retry and duplicate-attempt tests stopped before any
  new OAuth launch; do not classify this observation as a confirmed app defect.
- During the signed-out continuation, the owner reported selecting a Google
  account. A subsequent read-only check showed zero Auth sessions, an active
  Citizen with current consent, zero lawyer applications and the profile,
  contact and consent rows still present. The app still showed the cleared-
  choice/browser warning. Browser closure and the result of the selection were
  not established; no browser-closed acknowledgement or retry was performed.
- With explicit authorization to revoke the test Auth session, Codex signed out
  through the Android app: its entry screen appeared, and a read-only check
  showed zero Auth sessions while the sole active Citizen, profile, contact and
  consent receipt remained. After a process restart without clearing data, the
  branded signed-out start screen returned. Codex selected Lawyer interest and
  launched Google without selecting an account; returning to the app showed
  provider-waiting guidance. After another app process restart, entering the
  app again restored the waiting state with no second provider-launch control.
  Returning to sign-in cleared the choice and displayed the browser-may-still-
  be-open warning. A read-only check again showed zero sessions and no lawyer
  applications, with the protected application rows still present. Browser
  closure, actual retry, concurrent double-tap behavior and 30-minute expiry
  have not yet been verified. The earlier connection-refused error remains
  unexplained. Local device screenshots are ignored.
- Subsequent Android checks: with the existing signed-in Citizen, Codex opened
  the fresh-interest selector and separately selected and confirmed Lawyer and
  Citizen interest. Each returned to the signed-in account screen. Read-only
  development checks after Lawyer confirmation and after the final restart
  showed an active Citizen, current consent, one Auth session and zero lawyer
  applications. Codex stopped and restarted only the development app process;
  it subsequently returned to the signed-in account screen without clearing
  app data. This verifies the observed local choices and restoration for this
  account, not the initial OAuth registration or all account-switch paths.
  The earlier browser connection-refused error remains unexplained. Sign-out
  and signed-out OAuth scenarios were not repeated: revoking an Auth session
  may remove session records, and this checkpoint prohibits deleting records.
- Late Google return: the owner reports completing the previously opened
  browser flow after abandoning Lawyer interest. Codex observed the signed-in
  account screen and opened its fresh registration-interest selector: neither
  Citizen nor Lawyer was selected and confirmation was disabled. A read-only
  development database check showed an active Citizen with current consent,
  one Auth session and no lawyer application. The checked authorization and
  fresh-choice criteria passed. The earlier browser connection-refused error
  remains unexplained.
- 2026-12-18 continuation: ADB detected the Android phone and captured its home
  screen. After one successful app-switch command, the recent-activity metadata
  did not identify a Chrome or custom-tab activity. This does not prove the
  original Google page was closed; its state and the late-return result remain
  unknown. No new OAuth attempt or browser-closed acknowledgement was made.
  A read-only check reported the sole Google account as an active Citizen with
  current consent, zero sessions and zero lawyer applications. Further device
  testing stopped; do not mark late return or additional scenarios passed.
- Late-return continuation: the owner reported abandoning a Lawyer choice
  while leaving the browser open. Codex independently captured the development
  app displaying the cleared-choice warning and its browser-closed button; the
  button was not pressed. A read-only development database check reported an
  active Citizen with current consent, zero Auth sessions and zero lawyer
  applications for the sole Google user. An Android app-switch command did not
  return and was terminated; a subsequent screenshot still showed the warning.
  The browser's current state and the late-return outcome remain unverified.
  Further device interaction was stopped. Screenshots are kept under the ignored
  device-review evidence directory.
- The owner enabled Google and configured the development Android redirect.
  On the Android device, the owner observed Google returning to HaqSathi,
  successful account resolution with current consent, session restoration after
  reopening, sign-out, and a signed-out state after reopening again. These are
  owner observations, not independently witnessed device tests.
- A separate read-only query against `sobgiohswfmnifhkynbu` found exactly one
  Auth user with a Google identity and reported Citizen, active, current
  consent. A later count-only read-only inventory found one matching profile,
  account role, contact row and consent receipt, one Google identity, zero
  sessions, and zero rows in the other 18 application tables. The owner must
  privately confirm the account identity before any cleanup. Auth audit and
  other platform records were not fully inventoried.
- The owner reports one Android Google cancellation/return test: they selected
  Create account → Lawyer, opened Google, returned without completing sign-in,
  and used the return-to-signed-out action. The entry screen reappeared; after
  reopening Create account, neither role card was selected. This is an
  owner-observed UI result; waiting guidance, backend role/application state and
  late returns were not independently verified as part of this test.
- Remaining live cases include provider error/cancellation variants, 30-minute
  expiry, restart and account switch with pending intent,
  Citizen/Lawyer registration confirmation, existing-account sign-in and
  rejection of duplicate launches. Facebook remains untested live. The test
  account and its dependent records remain in development; any targeted
  cleanup requires a separate reviewed plan and explicit approval. No account
  or record was deleted during this checkpoint.

The dated entries below are historical; later checkpoints supersede their
statements that Google provider setup or all live OAuth remained unverified.

Phase 0 baseline approved by the owner on 2026-12-14. Phase 1 app bootstrap and Android acceptance completed; the local Supabase service runtime remains blocked by the missing container runtime. Update this file with date, changed paths, commands, actual results, unresolved issues and next task after each phase. Do not mark complete based on generated code alone.

| Phase | Pending work | Acceptance gate |
|---|---|---|
| 0 — decisions | [x] Read all docs/skills and final HTML; inspect environment; review free-tier/auth costs and architecture proposals; [x] owner approved baseline, architecture plan and latest database product directions | Baseline approved; reviewed Urdu localization, provider costs and retention policy remain production gates |
| 1 — bootstrap | [x] Initialize fresh Android Flutter app in the approved workspace; Git ignore/secrets; resolve dependencies; theme/locale/router shell; project-local Supabase CLI and config; [ ] local Supabase service stack (blocked: no Docker-compatible runtime) | Debug APK builds and launches on wireless physical Android; analyzer and widget test pass; no legacy code reused. Runtime blocker is recorded for Phase 2 |
| 2 — backend/auth | [~] Four migrations deployed to isolated development; pgTAP passed 212/212; all six concurrency orderings passed; approved synthetic fixture cleanup and post-check passed | All four migrations verified remotely; schema/RLS/grants match source; pgTAP 212/212 passes; all six concurrency orderings pass; only synthetic test records; no role escalation |
| 3 — rights/emergency | [ ] Reviewed content ingestion, offline search, exact text, speech/TTS, history, guide, SMS/dialer (FR6–14) | English/Urdu and offline tests; reviewed sources/helplines gate; no GPS storage or false legal claims |
| 4 — directory/requests | [ ] Discover, results, filters, portfolio, consent, send/decide/status, contacts (FR15–18,26,30–32) | Two separate real test accounts complete request flow; unauthorized contact blocked; retry/idempotency verified |
| 5 — case/earnings | [ ] New case, private/shared records, stages, hearing reminders, updates, client history, real analytics, external sharing (FR20–25,34) | Cross-client isolation tests; private fields never returned; correct money and progress; physical notification test |
| 6 — governance | [ ] Reports, moderation, dashboards, content editor/publish, audit (FR19,29,37,39–40) | Admin-only actions, rejected access, real counts, review gate; transactional audit |
| 7 — states and QA | [ ] Empty/loading/offline/location off/sent states (FR36); full 25-frame visual QA, accessibility, RTL, keyboard, performance, regression | All required FRs trace to tests; 5–8 usability participants as PRD; fixes recorded; full real-device demo |
| 8 — optional/release | [ ] Only approved optional FR11/voice features; deployment review, app signing/build, privacy/legal checks, staging then production if approved | No unresolved critical security/legal issues; approved deployment target; release APK verified; no paid services without approval |

## Flutter–Supabase integration preparation (Stage A)

- [~] Registration/OAuth review corrections: constrained debug callback
  parsing; cleared stale visible choices; added explicit post-consent choice
  recovery; disabled non-debug Android variants and non-debug development
  initialization; disabled Android debug cloud backup; copied and hash-verified
  the four real-device screenshots into the ignored evidence folder. The
  owner has approved allowing Google or Facebook sign-in to create a Citizen
  account for a person without one. Existing server roles remain authoritative.
  No hosted changes, live OAuth, migrations, RLS or RPC changes were made;
  signup settings and live behavior still require separately approved testing.
- [~] The English and Urdu social-entry notice now explains that continuing
  may create a Citizen account. The authentication controller, provider
  configuration and server-authoritative role boundaries are unchanged. A
  fake-backed widget regression checks the notice in both entry modes and
  languages without launching a provider.
- [x] Social-entry wording verification: `flutter gen-l10n` and
  `flutter analyze --no-pub` passed; the full Flutter suite passed 83 tests.
  No live OAuth, account creation or provider-setting change was performed.
- [x] Correction checks: Flutter localization generation and analyzer passed;
  the full fake-backed Flutter suite passed 82 tests. The debug Android build
  succeeded and its merged manifest has the development package, scoped callback
  and `allowBackup=false`. An attempted release APK build failed as intended
  (exit 1, no release APK); runtime initialization also rejects non-debug mode.

- [~] Owner-approved registration intent and Android debug callback follow-up:
  local citizen/lawyer hints, explicit post-consent confirmation and safety
  handling for browser cancellation, expiry, ambiguous returns and account
  switches are implemented for review. Lawyer applications are not submitted.
  Android debug uses the approved development ID and a matching debug-only
  callback; release identity and verified HTTPS links remain undecided. No
  provider settings, real sign-in, Auth users, hosted writes or migrations were
  changed. See `FLUTTER_INTEGRATION_PLAN.md` for setup and limitations.
  The 30-minute expiry is enforced while running and at next launch; if the
  process is stopped, stale preference bytes can remain until the next launch.
- [x] Local verification: `flutter gen-l10n` exit 0; `flutter analyze --no-pub`
  exit 0 with no issues; the complete fake-backed Flutter suite passed 76 tests.
  These tests do not verify live OAuth or Android callback delivery.
- [x] Android debug APK built and installed as a separate development package on
  the wireless Android 16 phone. The branded start, signed-out entry, role cards
  and selected Lawyer state were visually inspected without opening a provider.
  The first immediate PID check ran before process startup finished; a later
  check confirmed the app process and resumed activity. Live callbacks and
  authenticated states remain unverified.

- [x] Owner accepted the completed database foundation for development.
- [x] Reviewed the approved product flows, architecture, database contracts,
  four migration sources, Flutter shell, dependencies, local configuration and
  existing uncommitted changes. Proposed stages, screen/RPC map, security gaps
  and acceptance tests are in `docs/FLUTTER_INTEGRATION_PLAN.md`.
- [x] Baseline with project-local `PUB_CACHE`: `flutter analyze --no-pub`
  passed with no issues (exit 0); `flutter test --no-pub` passed its one shell
  widget test (exit 0). The restricted execution environment initially stalled;
  the existing Flutter SDK worked with the required outside-workspace access.
- [x] Owner accepted the integration plan and approved Stage B only.
- [x] Stage B: retargeted the Git-ignored config to the isolated development URL
  and matching development publishable key; added fail-closed URL/key pin
  validation, localized initialization failure handling and an overrideable
  Riverpod client provider. Offline cached crypto promoted to a direct
  dependency. No application authentication or hosted writes were performed.
- [x] Offline development pin check and read-only development Auth settings GET
  passed (HTTP 200); Flutter analyzer and 14 tests passed.
- [x] Owner accepted Stage B and approved Stage C1 OAuth foundation. Google and
  Facebook use an SDK adapter and testable Riverpod session controller; email/
  password is excluded and phone OTP deferred. Browser launch is not sign-in;
  dismissing the wait does not cancel an external browser. No live OAuth,
  Auth-user creation, provider changes or hosted writes were performed.
- [x] C1 offline checks: `flutter gen-l10n` exit 0; `flutter analyze --no-pub`
  exit 0 with no issues; `flutter test --no-pub
  --dart-define-from-file=supabase.local.json` exit 0 with 32 tests passed,
  including the 14 Stage B tests. Fakes cover provider launches, failures,
  session changes, cancellation of the waiting UI, races and disposal. This
  does not verify device callbacks or provider configuration.
- [x] Owner approved Stage C2: implemented server account-status resolution,
  fail-closed response parsing, retry, auth/session and foreground rechecks,
  and stable GoRouter refresh with role/active/consent policy. The only real
  route remains the branded public `/`; unknown paths return there. The policy
  is verified with a test-only protected route, not production role screens.
  `flutter analyze --no-pub` passed with no issues and the complete offline
  Flutter suite passed 48 tests. No live Auth/RPC call or hosted write occurred.
- [x] Owner accepted Stage C2 and approved Stage C3. Implemented branded
  Google/Facebook entry, provider waiting/cancellation guidance, retryable
  account states, restricted account and sign-out states, and explicit
  development-only consent through the existing RPC. Unknown versions fail
  closed; decline records nothing; success triggers a fresh status read.
- [x] C3 verification: `flutter gen-l10n` exit 0; `flutter analyze --no-pub`
  exit 0 with no issues; `flutter test --no-pub
  --dart-define-from-file=supabase.local.json` exit 0 with 56 tests passed.
  The six consent paragraphs exactly match the development-approved text.
  Widget tests include a narrow Urdu locale and fake OAuth/consent operations.
- [x] Android device review: the real debug app built, installed and launched
  on the wireless 23129RN51X (Android 16); Supabase initialization completed
  using the development configuration. Captured its start and signed-out auth
  screens. A separately installed, Git-ignored demo used only in-memory fakes
  to capture waiting, loading, error, inactive, suspended and consent states,
  including Urdu/dark mode and scrolling. The owner reviewed the demo; the
  saved real debug APK was reinstalled successfully. The installed package
  hash could not be read independently. No OAuth or consent write was initiated.
  Device checks used 720×1650 pixels, density 320 and text scale 1.0; other
  scales and actual authenticated backend behavior remain unverified. Debug
  startup reported skipped frames; release performance was not measured.
- [ ] Owner review of Stage C3. Role-registration intent and application
  onboarding, role workspaces, provider setup, deep links, costs, reviewed Urdu
  consent and authorized synthetic Android OAuth testing remain outstanding.
  The reference lacks status/error screen frames; their visual treatment needs
  design review. Privacy withdrawal and case-sharing contract gaps remain
  later-stage gates. No hosted operation or live OAuth was performed.
- [x] C2/C3 follow-up: preserved 12 Android screenshots in the Git-ignored
  `local-evidence/device-review-2026-12/` folder, with real and simulated
  captures separated and hash-verified. Active suspended lawyers with outdated
  consent may now review and accept it; they remain restricted afterward.
  Entry screens support a session-only English/Urdu switch. The approved
  development consent wording is unchanged.
- [x] Follow-up verification: `flutter analyze --no-pub` exited 0 with no
  issues; the complete `flutter test --no-pub
  --dart-define-from-file=supabase.local.json` suite exited 0 with 59 tests
  passed. Tests cover suspended consent renewal and continued restriction,
  inactive-account denial, and switching English/Urdu on entry and consent.
- [x] The updated real debug app built, installed and launched on the wireless
  Android phone. On its signed-out screen, English-to-Urdu-to-English switching
  was verified without selecting an OAuth provider. Three additional real-app
  screenshots were saved in the ignored evidence folder. The suspended-consent
  flow was tested with fakes only; no live Auth user or consent write was used.
- [x] Owner approved the registration-intent lifecycle and the Android
  development identity and callback strategy. The local intent, role cards
  and debug callback are implemented; the lawyer-application handoff remains
  future work. The hosted redirect allowlist, provider setup and live OAuth
  verification require separate approval. No provider or backend changes were
  made.
- [ ] Remaining Stages D–H: applicant workflows, discovery/requests,
  private/shared cases, later approved features, and device/release validation.
  Resolve privacy-withdrawal discoverability and other listed backend contract
  gaps before the affected feature; do not silently change migrations.

## Per-phase workflow
- Read relevant skill and specification; inspect existing files; plan a complete vertical slice. Implement smallest coherent change, add tests alongside implementation; preserve unrelated edits.
- Run `dart format` on changed Dart files, `flutter analyze`, `flutter test`; run targeted integration tests on physical device and `flutter build apk --debug` for completed phase. For backend changes run local migration reset (local only) and database tests. Record command/output and device; if unavailable mark blocked, not pass.
- Verify against actual HTML frame(s) and all applicable FR IDs, including role/permission errors and offline states. Update this file and any changed authoritative contract; do not create duplicate docs.
- Stop for approval at phase 0, material scope/security/cost changes, and before remote deployments. Otherwise proceed phase by phase only within authorized scope. Never commit or push without user permission; never overwrite user work.

## Phase 0 blockers to resolve
- English consent text is approved for development testing only; reviewed Urdu localization and production consent copy remain release gates.
- Case-share withdrawal is approved during suspension or outdated consent for active accounts; deactivated accounts remain blocked, without private case access.
- Confirm social auth provider setup/cost and phone OTP provider availability/cost; phone OTP remains deferred.
- Official constitutional text and qualified reviewer; helpline verification; no legal draft promoted to release.
- Storage exceptions for license evidence and voice; offline history encryption/sync/deletion.
- Approve account retention periods, legal-hold exceptions and deletion scope before any irreversible account deletion.
- Check current SDK/JDK/NDK and wireless device; the earlier Kotlin cache failure was resolved with a same-drive process-level Pub cache (see Lessons Learned).

## Current environment blockers
- The owner confirmed `haqsathi-app` (`sobgiohswfmnifhkynbu`) is the isolated Free development project; the protected original remains `qhcritemlfkjzujqcqij`. The owner deployed the four migrations, and saved runtime inventory confirms the matching migration versions and expected objects. Lint reports no schema errors, with owner-confirmed native exit code 0. Do not redeploy.
- Native Windows test tooling is ready: PostgreSQL Command Line Tools 18.7 (`psql`, `pg_dump`, `pg_restore`, `pg_isready`), Strawberry Perl 5.42.3.1, and `TAP::Parser::SourceHandler::pgTAP`/`pg_prove` 3.37 are installed under ignored `supabase/.temp/native-tools/`. The process-local PATH launcher works; no PostgreSQL server executable, Docker, or global PATH change was made. Migrations were run remotely per owner report; runtime inventory, pgTAP and six concurrency scenarios have since been verified as detailed below.
- Owner reports successful authentication through the development project's Session pooler and a client-side TLS check: PostgreSQL client 18.7 to server 17.12, `sslmode=verify-full`, TLS 1.3, cipher `TLS_AES_256_GCM_SHA384`. Subsequent Codex-run development pooler connections independently confirmed TLS 1.3 with `verify-full`; no credentials were shared. An earlier credential-free Codex `pg_isready` check against the direct endpoint returned `no response` (exit 2), which is superseded for connectivity by the successful Session pooler check.
- `supabase.local.json` remains Git-ignored and now points to the isolated development URL with its matching default publishable key; the original project key was not reused. Startup accepts only the exact development URL and approved public-key fingerprint. A development-only read-only Auth settings GET returned HTTP 200; no Auth users or hosted data were changed. Key rotation requires a reviewed pin update.
- The pgTAP SQL suite passed 212/212. The owner created and verified eight committed synthetic accounts and their app fixtures in development ref `sobgiohswfmnifhkynbu`. All six coordinated scenarios passed with observed blocking and independent read-only checks. Both sharing-withdrawal orderings retained citizen-readable snapshots and produced one withdrawal notice each. The separately approved cleanup committed, and post-cleanup checks confirmed zero synthetic app/Auth rows. See `docs/DATABASE_FOUNDATION_REPORT.md`.
- Flutter's default Pub cache is on C: while this workspace is on D:. Kotlin's stack trace confirmed a cross-volume relative-path failure. Set process-level `PUB_CACHE` to the ignored workspace `.pub-cache/` for each PowerShell development session; see README.

## Progress log
- 2026-12-16 Flutter Integration Stage B: implemented development-only offline configuration validation and key fingerprint pinning, a test-overridable Riverpod client provider, localized startup error handling and a placeholder-only configuration example. Retargeted the ignored config using the development project's matching publishable key; key values were not logged. Promoted already-cached crypto 3.0.8 to a direct dependency using offline resolution. Verified the local pin and development-only read-only Auth settings HTTP 200; `flutter analyze --no-pub` passed and `flutter test --no-pub --dart-define-from-file=supabase.local.json` passed 14 tests. All four migration hashes matched; `git diff --check` passed with line-ending warnings. The privacy withdrawal discoverability and later case-sharing lifecycle gaps remain unresolved gates. No authentication implementation, hosted writes, migration edits, commit or push. Await owner review before Stage C.
- 2026-12-16 owner-approved development synthetic cleanup completed: fresh preflight, tenant/TLS, exact fixture guard, four migration hashes and catalog comparison passed (exit 0). A single guarded cleanup transaction exited 0 with expected deletion counts, including 22 synthetic notifications and 12 synthetic audit events, and saved `COMMIT`. Independent post-cleanup verification exited 0: all 22 application tables and auth.users are empty; the original consent fingerprint and pgTAP 1.3.3 remain; application schema/policy/routine/privilege fingerprint and all four migration hashes match. Read-only platform checks confirmed 25 other Auth data tables empty and preserved content fingerprints for 85 Auth and four application migration-history records. A table-by-table zero inventory exited 0. Prior pgTAP and six concurrency journals remain available locally. See `docs/DATABASE_FOUNDATION_REPORT.md`. Flutter integration was not started.
- 2026-12-16 Scenario 06 passed: corrected local generator and line-by-line horizontal-whitespace checker; LF/CRLF, spaces, tabs and empty-line examples passed. All four migration hashes matched and `git diff --check` passed. Development `verify-full`/TLS 1.3 read-only precheck exited 0. The coordinator exited 0 and its ignored journal `concurrency_06_2026-12-15T20-33-39-110Z_18288_output.txt` recorded lawyer B PID 132375 blocked by admin A PID 132381, A suspension commit followed by B withdrawal and commit. Independent read-only postcheck exited 0, with matching pre/post snapshot fingerprint `af28cbe399f55b29241000651c41f071`, one withdrawal notice, original consent fingerprint and expected privacy, audit and relationships. All six final state booleans were true; read-only transactions rolled back. Final committed synthetic state: eight Auth users, five accepted/one cancelled requests, four cases, two withdrawn shares, zero active shares/case updates, 22 notifications and 12 audit events. No cleanup had been performed at this checkpoint. See `supabase/tests/concurrency_results.md` for limitations and evidence.
- 2026-12-16 Scenario 06 preparation stopped before database access: owner approved Scenario 06 only and required stopping on any unexpected result. A local Node command intended to derive read-only Scenario 06 diagnostic scripts from Scenario 05 stopped with `Error: Missing required source pattern: scenario05` (exit 1). The generator required that token in both source files, but it exists only in the post-run source; both destination writes were after the failing check, so no Scenario 06 diagnostic files were written. No connection, fixture mutation, concurrency execution, cleanup or migration change occurred during this attempt. Do not proceed until the owner reviews the error.
- 2026-12-16 coordinated Scenario 05 passed: owner approved only Scenario 05. The read-only `scenario_05_pre_run_verification.sql` exited 0, rechecked Scenario 04 and its privacy result, and captured the current client-readable shared snapshot fingerprint `3d7a70099757d24946855c8f595b39c4`. The development tenant connection used `verify-full` and TLSv1.3. The coordinator exited 0; ignored evidence `concurrency_05_2026-12-15T20-22-57-737Z_14072_output.txt` records lawyer A PID 132264, administrator B PID 132260, B blocked on A, A's sharing withdrawal and commit preceding B's completed suspension and commit. The coordinator state/privacy verifier exited 0. Independent read-only `scenario_05_post_run_verification.sql` exited 0 with verification transactions rolled back: exactly one withdrawn share and one withdrawal notice, accepted-request/lawyer/citizen relationship intact, lawyer suspended/unlisted but active, authenticated users lack direct private-case grants, citizen can still read the withdrawn snapshot and suspended lawyer cannot read private cases. The pre/post snapshot fingerprint matches, excluding the intentionally changed withdrawal timestamp. One suspension audit event exists. Totals: eight Auth users, five accepted/one cancelled request, four cases, one active and one withdrawn share, 21 notices, eleven audit events; consent fingerprint unchanged. This fixture has no prior case-update rows and no post-withdrawal case edit was attempted, so this run does not independently prove preservation of individual earlier updates or immutability under later writes; the passed pgTAP suite covers those sequential behaviors. Scenario 06 and cleanup were not executed.
- 2026-12-16 coordinated Scenario 04 passed: owner approved only Scenario 04. The read-only `scenario_04_pre_run_verification.sql` exited 0, rechecked Scenario 03 and its privacy result, and confirmed Scenario 04's accepted request, unshared filed case with original `Synthetic Case Type` and unchanged initial case values, active verified lawyer, administrator and current consent. The development tenant connection used `verify-full` and TLSv1.3. The coordinator exited 0; ignored evidence `concurrency_04_2026-12-15T20-16-14-509Z_18260_output.txt` records administrator A PID 131498, lawyer B PID 130736, B blocked on A, A's suspension and commit before B's expected `42501`; B's psql process exited 3 and disconnected, rolling back its aborted transaction. The coordinator state/privacy verifier exited 0. Independent read-only `scenario_04_post_run_verification.sql` exited 0 with both verification transactions rolled back: `Synthetic Case Type` and original case/private values remain, the accepted-request/lawyer/citizen relationship is intact, lawyer is suspended/unlisted but active, authenticated users lack direct private-case grants, citizen sees no unshared case/update, and suspended lawyer cannot read private cases. Existing request notices remain one received/one decided with zero cancellation; one suspension audit event. Totals: eight Auth users, five accepted/one cancelled request, four cases, two shares, 20 notices, ten audit events; consent fingerprint unchanged. Scenario 05 and cleanup were not executed.
- 2026-12-16 coordinated Scenario 03 passed: owner approved only Scenario 03. The read-only `scenario_03_pre_run_verification.sql` exited 0, rechecked Scenario 02 and its privacy result, and confirmed Scenario 03's accepted request, unshared filed case with original `Synthetic Case Type`, active verified lawyer, administrator and current consent. The development tenant connection used `verify-full` and TLSv1.3. The coordinator exited 0; ignored evidence `concurrency_03_2026-12-15T20-10-39-678Z_18844_output.txt` records lawyer A PID 130736, administrator B PID 130631, B blocked on A, A's case edit and commit preceding B's completed suspension and commit. The coordinator state/privacy verifier exited 0. Independent read-only `scenario_03_post_run_verification.sql` exited 0 with both verification transactions rolled back: `Synthetic Type Updated` remains on the filed unshared case, the accepted-request/lawyer/citizen relationship is intact, lawyer is suspended/unlisted but active, authenticated users lack direct private-case grants, citizen sees no unshared case/update, and suspended lawyer cannot read private cases. Existing request notices remain one received/one decided with zero cancellation; one suspension audit event. Totals: eight Auth users, five accepted/one cancelled request, four cases, two shares, 20 notices, nine audit events; consent fingerprint unchanged. Scenario 04 and cleanup were not executed.
- 2026-12-16 coordinated Scenario 02 passed: owner approved only Scenario 02. The read-only `scenario_02_pre_run_verification.sql` exited 0 and confirmed Scenario 01's state plus Scenario 02's sent request, active verified/listed/available lawyer, administrator and current consent. The fixed development tenant connection used `verify-full` and TLSv1.3. The coordinator exited 0; ignored evidence `concurrency_02_2026-12-15T20-05-03-711Z_15908_output.txt` records administrator A PID 130631, lawyer B PID 130644, B blocked on A, A commit, then B's expected `42501` and psql process exit 3; disconnect rolled back B's aborted transaction. Coordinator state/privacy verifier exited 0. Independent read-only `scenario_02_post_run_verification.sql` exited 0, including the scenario privacy verifier, and both read-only transactions ended `ROLLBACK`: Scenario 02 request cancelled, lawyer suspended/unlisted but active, phone shares false, one cancellation notice, no decision notice and one suspension audit event. Totals: eight Auth users, five accepted/one cancelled request, four cases, two shares, 20 notices, eight audit events; consent fingerprint unchanged. Scenario 03 and cleanup were not executed.
- 2026-12-16 coordinated Scenario 01 passed: the default network sandbox denied a read-only connection with Windows error 10013. The explicitly approved unsandboxed connection succeeded to development tenant `postgres.sobgiohswfmnifhkynbu` with `verify-full` and TLSv1.3. Owner authorized Scenario 01 only. The Node/psql coordinator exited 0; ignored evidence `concurrency_01_2026-12-15T19-55-47-155Z_5988_output.txt` records A PID 129854, B PID 129850, B waiting on A at a `Lock`, A operation and commit before B completion and commit, and verifier exit 0. The independent read-only `scenario_01_post_run_verification.sql` exited 0 and output ended `ROLLBACK`: request accepted, lawyer suspended/unlisted but active, phone shares false; one decision notice and zero cancellation notices for the request; one suspension audit event. Totals: eight Auth users, one sent/five accepted requests, four cases, two shares, 19 notices, seven audit events; consent fingerprint unchanged. No scenario 02 or cleanup executed.
- 2026-12-16 post-rollback and coordinator preparation: owner reports A timed out with `25P03`, B rolled back and post-rollback verifier exited 0. Reviewed `concurrency_01_rollback_verify_output.txt`: assertion block completed, transaction ends `ROLLBACK`, and its full SHA-256 `88E20D0CCE9C486DCF97255587BEB06B3377EE8548C45A4DF2DD20170C2DEE1F` matches `concurrency_fixture_verify_output.txt` byte-for-byte. This verifies the same checked fixture counts, roles, consent, requests, cases, sharing, notices, audit and IDs; it is not a comparison of every database column. Prepared `concurrency_coordinator.js` for one scenario per invocation with preconditions, two transaction sessions, PID-based automatic blocking observation, bounded timeouts, outcome verification and ignored evidence output. Offline simulated six control-flow paths and six stop conditions (precondition error, early B return, observer error, uncertain A/B commit, failed final verification); `node --check` passed for both scripts. These simulations do not parse SQL or exercise real `psql` or PostgreSQL. Added per-scenario privacy checks to the SQL verifier, also unexecuted. No live coordinator run, concurrency retry, migration change or cleanup was performed. Wait for owner approval before retrying 01.
- 2026-12-16 Scenario 01 error clarification: the owner supplied B's console output. PostgreSQL returned `55P03`, `canceling statement due to lock timeout`, while `app_private.suspend_verified_lawyer` attempted `SELECT ... FOR UPDATE` on `app_private.lawyer_credentials`; B then returned `ROLLBACK`. A's earlier decision returned successfully inside its open transaction. The observer was run after B had aborted and therefore did not capture its blocker; neither a passed scenario nor the precise blocker can be asserted from the observer output. The interaction delays exceeded the practical coordination window for a 20-second `lock_timeout`; no retry is authorized. Post-rollback fixture verification is requested, not yet completed.
- 2026-12-16 Scenario 01 attempt stopped: owner-approved A decision returned within an open transaction, but the observer (exit 0) showed PID 126742 idle in transaction and PID 126762 idle in transaction (aborted), with `session_b_blocked_by_a = f`. Both session logs contain `ROLLBACK` statements, but at inspection their completion tags and any fresh verification output were absent; owner was performing B-then-A rollback. `psql -L` recorded the B suspension query but not its server error/SQLSTATE; its cause cannot be determined from the saved files. Possible timeout or cancellation is not established. The owner must run the existing read-only fixture verifier after both rollbacks and provide the saved output; compare it with the initial fixture map and counts. Scenario 01 is not passed and must not be retried without separate approval.
- 2026-12-16 owner-run concurrency fixtures: reviewed ignored `concurrency_fixture_setup_output.txt` and `concurrency_fixture_verify_output.txt`. Setup shows eight Auth inserts, six lawyer applications/reviews, six generated requests, four cases, completed fixture assertions and `COMMIT`; verification shows completed `DO`, 13 count rows, six scenario mappings and `ROLLBACK`. Both maps agree on all six request IDs and four case IDs. Verified counts: eight Auth users, profiles, roles, contacts and consent receipts; six verified/listed/available lawyers and credentials; six requests (two sent, four accepted); four filed unpaid cases and private rows; two active client shares; 18 expected notifications and six admin approval audit events. Verification assertions also cover role identities, current consent, case participants and absence of unrelated workflow/catalog rows. Native process exit codes were not supplied separately. Scenario 01 and all other concurrency scenarios remain unexecuted.
- 2026-12-16 Stage B fixture setup authorized: reviewed the latest owner-run preflight output (22 empty app tables, zero Auth users, original consent fingerprint, `ROLLBACK`). Owner reports connection verification and preflight exit codes 0. The local runner lacks the authenticated development session settings; no setup or database write was run. Strengthened `supabase/tests/concurrency_fixture_verify.sql` to assert account roles, lawyer review, accepted request/case relationships, initial case/private state, sharing, expected audit/notification counts and absence of unrelated rows. This revised verifier has not yet been executed or server-parsed. Owner runs guarded setup once, then the read-only verifier; report and stop before scenario 01.
- 2026-12-15 Stage A corrections: the scenario 03 updated case type is allowed only for its fixed lawyer, citizen and accepted request key; final verification checks both edit-case types. The generated ID map now prints before COMMIT and is provisional until commit acknowledgement. Added per-scenario read-only verification and corrected blocking direction and cancel/rollback order. Local Node source checks passed for six fixture mappings, request/case/share expectations, pre-commit ID reporting, the narrowly scoped exception, verifier slots, blocking direction, and expected notification/audit totals. Nine concurrency SQL files passed local whitespace, dollar-tag and psql-conditional balance checks; `git diff --check` passed with line-ending warnings. All four migration SHA-256 hashes still match the recorded deployment baseline. These checks do not parse or execute SQL. Setup and verification SQL have not been run; no concurrency fixtures, cleanup, migrations or hosted data were changed. Await explicit Stage B execution approval.
- 2026-12-15 Stage A preflight review: owner-provided `concurrency_preflight_output.txt` contains a completed read-only transaction, zero rows across 22 application tables and Auth, and consent fingerprint `a721bc9eb13339e3c7e3db8c2fc81a7e`. The output does not identify the project reference or show a native exit code/TLS, so target identity still depends on the owner's checked development connection. A static review found the planned scenario 03 changes `case_type` to `Synthetic Type Updated`, while the shared final-verification/cleanup scope guard rejects any type other than `Synthetic Case Type`. Correct and review this test-harness inconsistency before persistent setup. The setup checks key fixture invariants in one transaction, but not every possible unexpected field; its post-commit ID query cannot roll back a successful commit. No setup, concurrency test or cleanup was executed during this review.
- 2026-12-14 Phase 0 approved; no application implementation occurred before approval.
- 2026-12-14 Phase 1 created the fresh Flutter Android shell, Riverpod/GoRouter/Supabase Flutter dependencies, ARB localization, theme/router, local Supabase CLI config, root Git ignore rules, and an empty Git repository (no commit).
- Verification: `flutter pub get` passed; `dart format lib test` formatted 8 files; `flutter analyze` passed with no issues; `flutter test` passed (1 widget test); `flutter build apk --debug` passed; `flutter run -d adb-B67LTW6XKJAQTCGI-JdyMsY._adb-tls-connect._tcp --debug --no-resident` built, installed and launched on wireless device 23129RN51X (Android 16/API 36).
- Build diagnosis: default Pub cache on C: and Android project on D: caused Kotlin `different roots` incremental-cache failure. A same-drive process-level `PUB_CACHE` fixed it. An attempted Kotlin plugin upgrade did not fix the issue and was reverted to Flutter's generated 2.4.20 baseline.
- Supabase CLI `3.6.0`; `supabase init` passed. `supabase start` was not run because no container runtime is installed. At the original Phase 1 bootstrap, hosted connectivity had not yet been checked; no real auth, migrations, or RLS verification was performed.
- Next: continue with the approved Phase 2 schema/auth/RLS vertical slice when its decisions and validation environment are ready. Do not install Docker. Before release, replace `com.example.haqsathi` with an owner-approved unique Android application ID.
- 2026-12-14 Supabase client startup was integrated into the existing Riverpod entry point using `String.fromEnvironment`; local `supabase.local.json` supplies the URL and publishable key and is excluded by `.gitignore`. Existing `supabase_flutter` ^2.18.5 was retained; `flutter pub get` passed.
- Hosted connection verification: `curl.exe` GET to the project's `/auth/v1/settings` endpoint using the publishable `apikey` header returned HTTP 200. No user sign-in, database query, schema change, migration, paid provider, or deployment was performed.
- Supabase app verification: `dart format lib/main.dart`, `flutter analyze`, `flutter test` (1 widget test), and `flutter build apk --debug --dart-define-from-file=supabase.local.json` passed. `flutter run -d 'adb-B67LTW6XKJAQTCGI-JdyMsY._adb-tls-connect._tcp' --debug --no-resident --dart-define-from-file=supabase.local.json` installed and launched on wireless device 23129RN51X (Android 16/API 36); app log confirmed Supabase initialization.
- Next: wait for an existing Docker-compatible runtime before local schema/RLS tests; do not install Docker. Continue backend implementation only within approved PRD decisions and do not deploy migrations without owner approval.
- 2026-12-15 concurrency Stage A prepared: reviewed all six orderings; added fixed synthetic account UUIDs and request idempotency keys, guarded transactional fixture setup, read-only baseline/setup/result verification, a `pg_blocking_pids` observer, and an explicit-ID cleanup preview/transaction. Cleanup checks restrictive-FK dependencies and synthetic audit retention. All four migration SHA-256 hashes still match the recorded deployment checkpoint. Static review only; hosted preflight could not run because this workspace process lacks the owner's target PG environment/CA configuration. No database writes, concurrency runs, cleanup, migration changes, commits or pushes occurred. Await owner review before any setup execution.
- 2026-12-14 Phase 2 draft prepared: `supabase/migrations/20261214132350_core_schema_security.sql` and `20261214132353_workflow_rpcs.sql` were created by the installed Supabase CLI and filled with the relational model, constraints/indexes, RLS, explicit grants and guarded workflows. `supabase/tests/core_rls_workflows_test.sql` contains synthetic pgTAP fixtures for separate citizens, a lawyer applicant/verified lawyer and an administrator; the test transaction rolls back its fixtures.
- Scope: credentials and contacts are private-schema only; the public lawyer directory is a separate safe projection; requests are idempotent and decided once; case notes/fees are isolated; case shares expose only the selected client's projection; stage changes are ordered. No legal/helpline fixtures, citizen GPS, storage, ratings, payment processing, admin self-provisioning, migration deployment or hosted DB write were added.
- Validation: hosted Auth settings returned HTTP 200; a zero-row `public.profiles` REST probe returned HTTP 404. The hosted OpenAPI schema was not inspected because it requires a secret API key, which was not requested. `supabase test db` was not run: local PostgreSQL containers are unavailable and Docker installation is prohibited. The migrations and pgTAP cases remain unexecuted pending an isolated runtime and review.
- Final draft review added database-level participant identity constraints, composite case-to-lawyer/share/update foreign keys, null-safe workflow validation, a row lock preventing case updates racing case closure, and explicit execute permission for question-history article validation. pgTAP now also covers article validation and prevents admins from directly reading citizen contacts or private case details. Static checks confirm all 22 tables enable RLS and each public table has a policy; all SECURITY DEFINER functions set an empty search path and client RPC grants are scoped to `authenticated`. These are source audits only, not SQL execution.
- Earlier next step at this initial draft was owner review, resolution of consent/suspension/deletion/progress/earnings semantics, and an isolated test runtime. It is superseded by the correction and current next step below.
- 2026-12-14 Phase 2 migration correction: replaced the 1,320-line workflow draft with focused `20261214154137_auth_directory_security.sql`, `20261214154139_request_case_workflows.sql`, and `20261214154141_admin_moderation_audit.sql`, retaining the core schema migration. The superseded workflow file was removed so CLI migration ordering cannot replay stale object names or duplicate policies.
- Skills: all nine installed skill directories were discovered; Supabase/PostgreSQL security, RLS, schema, FK-index, locking and keyset-pagination guidance was applied. Flutter/Dart clean-architecture boundaries were preserved; UI/layout and Dart-test workflows required no code changes in this SQL-only slice.
- Corrections include active/current-consent/verified-lawyer gates; current-consented public directory; both parties' per-request phone sharing; explicit case sharing plus current client consent; private case data separation; rejected applicant correction/resubmission; Auth-user bootstrap/backfill without metadata role elevation; bounded audit keyset paging; explicit FK delete actions and private type/function grants; canonical profile display-name synchronization; credential match constraints; report resolution/suspension; case editing and six-stage progress.
- RLS tests use fixed synthetic Auth identities and transaction rollback. Source coverage includes least-privilege grants, RLS on all application tables, no role escalation, current-consent enforcement, lawyer visibility and suspension, two-party phone choices, case privacy/sharing, applicant resubmission, audit paging, report handling, and stage/fee transitions. The original 150-assertion suite was expanded during finalization; see the latest count below. It remains unexecuted.
- Final source review corrected an undefined alias in the verified-lawyer helper and added the current-consent condition to public directory eligibility. The RLS pgTAP check now also asserts the expected 22-table inventory, so missing tables cannot pass by omission. Static checks confirm these draft invariants; PostgreSQL has not parsed or executed the migrations.
- Prior pre-deployment checkpoint (before the newly approved lifecycle changes): static checks found 22/22 tables with RLS, 16/16 public tables with policies/revokes, explicit foreign-key deletion behavior and fixed `search_path` on privileged functions. This checkpoint extends the drafts and does not imply PostgreSQL execution.
- No migration was deployed, no hosted database was modified/read, no privileged credential was used, no Docker/dependency was installed, and no application/UI code or approved design was changed. Windows `.git` ownership repair and its safe diagnosis are recorded in `docs/LESSONS_LEARNED.md`.
- Owner-approved directions now reflected in local drafts: consent renewal by version; cancel/notify pending requests on suspension; manual admin reinstatement with explicit listing choice; phone-share withdrawal; case-share withdrawal with read-only history retained; 0..N cases per accepted request; PKR and Asia/Karachi/`paid_at` earnings rules; hide public counts; manual reports; defer phone OTP and account deletion. English consent is approved for development testing only; reviewed Urdu localization and the account retention policy remain open. No earnings RPC, deletion endpoint, ratings, voice storage, optional AI or legal-content seed was added.
- At the prior pre-deployment checkpoint, next work was owner review of local drafts; that checkpoint is superseded by the product/environment preparation below.
- 2026-12-14 pre-deployment review: narrowed `app_private.is_active_contact_account(uuid)` to internal use and added a self-scoped `has_active_contact_account()` helper for RLS. Added pgTAP source assertions for the privilege boundary and corrected the RLS inventory assertion.
- PRD cross-check: FR-22 local reminder delivery and FR-24 notification delivery/realtime remain app/runtime work; FR-25 earnings aggregates, FR-32 safe public case-count semantics, FR-37 admin aggregates and FR-39 content writes are not implemented in this foundation. They are explicitly recorded as later work or owner decisions, not represented as completed.
- This checkpoint added `ensure_auth_user_rows()` as the shared Auth trigger/backfill path, an internal account-state row-lock helper for submissions/decisions/case writes, suspension cancellation notifications, manual reinstatement, phone-share revocation, and case-share withdrawal that freezes the client snapshot while preserving read-only history. `docs/USER_FLOWS.md` includes the withdrawal warning copy.
- Test-source additions cover the pre-trigger Auth-user backfill, role metadata rejection, a second verified lawyer and bidirectional private-case isolation, one-to-many case links, consent version renewal, phone and case withdrawal, suspension cancellation/notification, and manual reinstatement. Two-session decision/suspension and case-edit/suspension scenarios are in `supabase/tests/concurrency_scenarios.md`; they are manual and unexecuted.
- Current service check: the owner confirms this isolated development project is on Free. Quota usage and any future SMS provider pricing have not been independently checked. Free-plan recovery remains stop-and-inspect followed by a reviewed forward correction; do not reset/delete the project.
- CLI help was read successfully with process-local telemetry disabled. It confirms `projects list --output-format json`, `migration list --remote=<ref|branch|url>`, `db lint --remote=<ref> --schema <schemas> --fail-on error`, `db push --remote=<ref> --dry-run`, `test db --remote=<ref>`, and `db dump --remote=<ref> --file <path>`. No target migration, lint or test command ran.
- Verification: `supabase projects list --output-format json` was attempted and failed before reaching Supabase with `AccessTokenRequiredError`. The local lint attempt still fails at `127.0.0.1:54322` (`ECONNREFUSED`). Static source audit: four migrations; 22/22 application tables with RLS; 30 policies; 16/16 public tables with policies and explicit revokes; 25 foreign-key references with delete behavior; 38 `SECURITY DEFINER` definitions with empty `search_path`; 24 public RPC definitions; no direct client table grants in `app_private`; and 203 pgTAP assertion calls in a rollback transaction. `git diff --check` passed at final review. These are source checks only; no SQL parser or runtime test passed.
- The ignored `supabase.local.json` still targets protected project `qhcritemlfkjzujqcqij`; leave it unchanged during this database deployment. All deployment commands must use explicit `--remote=sobgiohswfmnifhkynbu`; do not use an implicit linked target.
- No migration was deployed and no hosted database contents were changed by Codex. No credentials were exposed, no Docker/server was installed, and no Flutter integration, UI change, commit or push occurred. The owner-reported TLS handshake is recorded above; no pgTAP or concurrency test ran.
- Next: present the exact explicit-ref push command and wait for the owner's separate approval. After a successful push, perform read-only schema checks. Before pgTAP, inspect whether `pgtap` is already available; obtain separate approval before any extension installation/change and before running its synthetic administrator fixture. Obtain separate approval before synthetic administrator provisioning and committed fixtures for concurrency checks.
- 2026-12-14 development-readiness checkpoint: English consent is approved for development testing only; production requires reviewed Urdu localization. `withdraw_case_sharing` now permits an active lawyer with verified or suspended credentials to revoke sharing despite stale consent, while denying deactivated accounts and returning no private case data. Regression source tests cover deactivation denial, withdrawal while suspended, stale-consent idempotency, notification uniqueness and no private-case access. The manual race plan now covers both lock orderings for suspension versus share withdrawal.
- Historical runner limitation: earlier unauthenticated CLI project/list/query attempts failed with `AccessTokenRequiredError`; the owner later confirmed the exact project, zero remote migration records and successful explicit-ref dry run. CLI 3.6.0 help was rechecked locally with telemetry disabled and confirms `migration list --remote=<ref|branch|url>` and `db push --remote=<ref>` syntax. Do not treat the earlier runner errors as contradicting the later owner confirmation.
- `supabase.local.json` still references protected project `qhcritemlfkjzujqcqij`; before Flutter backend verification, change only the ignored local URL and matching publishable key to the development project. This change was not applied. No Docker or PostgreSQL tooling was installed. Static test inventory is now 212 pgTAP assertion calls plus manual two-session scenarios; no database tests have executed.
- 2026-12-15 continuation: source audit reconfirmed 212 pgTAP assertion calls and the rollback wrapper. The new stale-consent share fixture follows all unfiltered `case_shares` count assertions; subsequent assertions filter by case ID, so it does not shift those expected counts. This is source inspection only. Hosted identity/data/history checks and the migration dry-run remain unverified because the runner lacks CLI authentication; no hosted operation or test execution occurred.
- 2026-12-15 owner environment confirmation supersedes the prior runner-only limitation: development target `haqsathi-app` / `sobgiohswfmnifhkynbu` is Free, empty, disposable and contains no real users or application tables; owner reports remote migration history `0`. Owner ran `npx supabase db push --remote=sobgiohswfmnifhkynbu --dry-run`; it listed, without applying, `20261214132350_core_schema_security.sql`, `20261214154137_auth_directory_security.sql`, `20261214154139_request_case_workflows.sql`, and `20261214154141_admin_moderation_audit.sql` in order. Codex did not repeat authenticated hosted commands.
- Pre-deployment runtime plan documented in `docs/SUPABASE.md` and `supabase/tests/concurrency_scenarios.md`: use native `psql` plus Perl `pg_prove`, TLS-verified session-pooler credentials in a restricted local Windows password file, run the rollback-wrapped 212 pgTAP calls after migrations are applied, then six two-session synthetic concurrency orderings. At that pre-deployment checkpoint no tests or migrations had run; since deployment, no runtime tests have been executed.
- 2026-12-15 native test-tool setup: official PostgreSQL 18.7 and Strawberry Perl 5.42.3.1 SHA-256 checks matched; `psql`, `pg_dump`, `pg_restore`, `pg_isready`, Perl, `pg_prove` 3.37 and the pgTAP adapter loaded successfully. The local activation file is Git-ignored. Codex's only database reachability probe was credential-free `pg_isready` to the direct endpoint (`no response`); the owner subsequently confirmed successful authenticated Session pooler TLS verification. No SQL test or migration was run/applied.
- The owner reports that migration deployment completed successfully. Do not push again. The owner-authenticated VS Code terminal must provide the remote migration-list and `db lint` outputs; Codex will review sanitized output and query results without requesting credentials. The ignored Flutter local config still targets the protected project and must be changed locally before any future Flutter integration; it was not changed here.
- Resume preflight: owner confirms Session pooler login and TLS 1.3 (`TLS_AES_256_GCM_SHA384`) with `verify-full`, PostgreSQL client 18.7 and server 17.12. The four current migration names match the successful dry-run list. No migration SQL edits occurred during the later tool/documentation setup or this resume; the recorded file modification times are 2026-12-14 23:00–23:16 and 2026-12-15 00:04 (workspace local time). The prior dry run did not record file hashes, so current hashes are saved below as the comparison baseline for the next preflight.
- Current migration SHA-256: `20261214132350_core_schema_security.sql` `C0CE8D7D9773EE626BF0668E8C4A087E49F55C500BA5D39C445364498FE0B138`; `20261214154137_auth_directory_security.sql` `04EAD07D57EDE32009314FF495E9F2398CDABF11332659D8554AA9D7FFF17207`; `20261214154139_request_case_workflows.sql` `4CCC487AD663B622C92D1796D1E7A76888E9EA1CD9B0CD01C2996C66F13E45CA`; `20261214154141_admin_moderation_audit.sql` `686ACDA8DF07C009EC7E188DAB34BE6283E4CB42B89EBFADF9AE074CFC15845C`.
- Final source preflight found no `DROP TABLE/SCHEMA/FUNCTION/POLICY`, `TRUNCATE`, `DELETE FROM`, `ALTER TABLE ... DROP`, or `CREATE EXTENSION` statements in the four migrations. This source scan is not PostgreSQL runtime validation. The pgTAP SQL does contain `CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions`; inspect extension availability and get separate owner approval before changing extension state.
- 2026-12-15 post-deployment checkpoint: the owner reports `npx supabase db push --remote=sobgiohswfmnifhkynbu` completed with `Finished supabase db push`; no redeployment is authorized or needed. Current migration hashes still match the pre-deployment baseline. The migration-list and `db lint` result text was not supplied, so do not report those checks as passed until reviewed.
- Read-only inventory is prepared at `supabase/diagnostics/post_deploy_schema_inventory.sql`. Source expectations are 22 application tables (16 `public`, 6 `app_private`), 30 policies, 25 foreign keys, 43 unique routine names (24 public, 19 private), and 38 `SECURITY DEFINER` functions. The file checks the remote migration versions, pgtap extension, RLS settings, policies, foreign keys, routine security/execute rights, table/routine grants and schema privileges inside a read-only transaction. It has not been executed.
- Next: obtain sanitized owner output from `npx supabase migration list --remote=sobgiohswfmnifhkynbu` and `npx supabase db lint --remote=sobgiohswfmnifhkynbu --schema public,app_private --fail-on error`; run the prepared `psql` inventory from the verified Session pooler. Check pgTAP availability before testing. Obtain separate approval before extension creation/change, before the synthetic administrator fixture, and before committed concurrency fixtures. No pgTAP or concurrency test has passed.
- Post-deployment verification update (owner-reported): all four local/remote migration versions match; database lint reported no schema errors for `public` and `app_private`; 22 application tables exist (16 public, six private), all with RLS; 30 policies, 25 foreign keys and 44 live routines were reported; pgTAP is absent. These aggregate results agree with source counts except that the live routine count exceeds the 43 application-defined routines by one. The additional routine was identified as `public.rls_auto_enable`; its actual origin, owner, body, event trigger, grants and search path remain unverified. The complete inventory output and successful final transaction completion have not been reviewed by Codex.
- `supabase/diagnostics/post_deploy_privileges.sql` prepares read-only catalog checks for that routine and its event trigger, effective table and column privileges, and default ACLs. The earlier inventory lists routine execute and schema privileges but omits column privileges and does not prove role exposure or API configuration. Compare complete sanitized outputs to the migration grants and policies before declaring security parity. Source review previously found 38 application `SECURITY DEFINER` functions with empty search paths; corresponding live settings remain unverified.
- Next: obtain complete sanitized inventory/lint outputs and run the supplemental read-only metadata query from the verified development connection. Request separate explicit approval before pgTAP extension installation and synthetic administrator fixture creation. The 212 pgTAP assertions and six concurrency scenarios remain unexecuted; committed concurrency fixtures require their own approval.
- Owner-executed diagnostics reviewed: both SQL inventory files end in `ROLLBACK`; the lint output identifies development ref `sobgiohswfmnifhkynbu`, checks `public` and `app_private`, and reports `No schema errors found` (PowerShell wrapped CLI stderr as `NativeCommandError`; process exit code was not captured). The remote migration table contains all four expected versions; 22 tables have RLS, and all 30 source policy names and 43 application function names appear. All 38 application `SECURITY DEFINER` routines report an empty search path. pgTAP is absent. The original inventory was catalog-only: these results do not establish complete functional equivalence of policy predicates, FK definitions or routine bodies.
- Supplemental effective privilege output shows no direct client rights on private tables/columns, public client column writes match source grant lists, and no app-defined public RPC is anonymously executable. The extra `public.rls_auto_enable()` is a `postgres`-owned `SECURITY DEFINER` event-trigger function using `pg_catalog`; enabled event trigger `ensure_rls` targets creation of public tables. Its null ACL gives PUBLIC execute, although event-trigger functions cannot be invoked as ordinary functions; its historical origin is unproven. Public tables also retain service-role TRUNCATE/REFERENCES/TRIGGER access from defaults, outside the migration's explicit client revokes. Review these platform/default privilege observations before asserting complete least-privilege parity; no grants were changed.
- The owner conditionally approved installing pgTAP and transaction-wrapped synthetic administrator fixture only if all checks pass; broader privilege/predicate parity, dashboard schema exposure and verified connection identity remain open. Additionally the test file temporarily replaces `app_private.current_consent_version()` inside the rollback transaction; earlier owner instructions prohibit changing existing functions without approval. Obtain explicit authorization for that temporary replacement before running the suite. No extension, fixtures or tests were executed. Separate approval remains required for committed concurrency fixtures.
- The owner subsequently explicitly authorized the temporary consent-function replacement within the rollback-wrapped test and, once remaining verification passes, installation of pgTAP and execution with synthetic fixtures in `sobgiohswfmnifhkynbu`. This supersedes the prior request for that authorization. Persistent concurrency fixtures remain unauthorized. The saved inventory confirms 25 FK delete actions (22 RESTRICT and three CASCADE), matching source counts; it does not by itself prove matching column mappings, policy expressions or routine bodies. All 38 application security-definer routines have the expected empty search path in the live inventory.
- Prepared `supabase/diagnostics/final_pretest_inventory.sql` to collect live routine definitions, the consent function's pre-test definition fingerprint, pgTAP availability, session search path and count-only application/Auth baselines in one read-only transaction. The earlier inventory already contains live policy predicates and FK definitions. Compare them to migration sources before using the conditional testing approval. The runner still has no owner session database connection variables or credentials, so this diagnostic and lint exit-code capture must be performed in the owner's authenticated terminal. No pgTAP assertions or rollback verification has executed.
- The owner's attempted final pretest diagnostic created `supabase/diagnostics/final_pretest_output.txt` as a zero-byte file. No diagnostic output, completed transaction, connection status or native lint exit code can be verified from it. Repeat the read-only owner-terminal command, then inspect the exit code and saved output before advancing the testing gate. The file remains Git-ignored.
- The owner later completed the final pretest inventory and reports remote lint exit code 0, with no errors in either schema. The captured inventory ends in `ROLLBACK`; its native exit code was not recorded. All 22 application table counts and the Auth user count are zero. pgTAP 1.3.3 is available but absent, and the connection user can use/create in `extensions`. The consent function fingerprint before testing is `a721bc9eb13339e3c7e3db8c2fc81a7e`. All 43 captured application function bodies match migration source after whitespace normalization; all 25 FK mappings and delete actions match. The 30 policy names, roles, commands and principal predicate terms match source; pg_get_expr formatting changes mean this is a source comparison, not a formal proof of semantic equivalence. Live RLS behavior remains untested.
- The owner authorized pgTAP installation, rollback-wrapped synthetic fixtures and the temporary consent function replacement once verification passes. No persistent concurrency fixtures are authorized. The runner does not have the owner's DB authentication, so the owner must run the approved installation and pgTAP commands. `supabase/diagnostics/post_pgtap_verification.sql` is prepared to capture the function fingerprint and all row counts after the test; compare with the zero baseline and original fingerprint. No installation, pgTAP assertion, test failure, or post-test verification has yet executed.
- First pgTAP runtime checkpoint (owner-reported): pgTAP 1.3.3 was installed; of 212 planned assertions, 77 executed (59 passed, 18 failed) and 135 were unexecuted; `pg_prove` exited 1 and the PostgreSQL subprocess exited 3. The owner reports all 18 assertion failures had the expected SQLSTATE but unexpected-message failures. Execution stopped at the nested data-modifying CTE. No complete test transcript was saved in the workspace; do not claim to have independently verified individual failures. Owner-reported post-test verification exit code was 0; the saved output independently confirms zero Auth users, zero rows across all 22 application tables and restored consent-function fingerprint `a721bc9eb13339e3c7e3db8c2fc81a7e`, ending in `ROLLBACK`.
- Test-only harness correction: all 53 `throws_ok` calls now supply SQLSTATE, `NULL` expected message and the existing description as four arguments; 212 assertions remain under explicit `plan(212)` with `finish()` and `ROLLBACK`. The modifying CTE is top-level; an authorization test uses a synthetic UUID instead of a not-yet-assigned setting; report/cancelled-request/reinstatement checks now use the intended authorized or suspended actor; audit cursor setup uses `DO`/`PERFORM` so it does not emit non-TAP rows. Source scans confirm all 53 overloads, 212 assertions, no settings read before assignment and no other nested modifying CTE of the inspected form. Four migration hashes still match their deployed baseline. The corrected suite has not been executed or parsed by a PostgreSQL server.
- Next: the owner runs the corrected pgTAP suite once against the isolated development project using the existing verified Session pooler configuration, then runs `post_pgtap_verification.sql` regardless of the test outcome. Capture both exit codes, the full `pg_prove` report, the consent-function fingerprint and all table/Auth counts; report actual failures and do not create concurrency fixtures. The owner has already approved this rollback-wrapped test; no migration or extension installation is needed.
- Second runtime: saved `second_pgtap_output.txt` reports 94 assertions run and zero assertion failures, followed by PostgreSQL subprocess exit 3 and `pg_prove` failure; 118 of 212 were not executed. Owner reports `pg_prove` exit 1 and post-test verification exit 0. The saved post-test verification ends in `ROLLBACK` and independently confirms all 22 application tables and Auth contain zero rows, with original consent function fingerprint `a721bc9eb13339e3c7e3db8c2fc81a7e`.
- Root cause: the second lawyer's profile defaulted to `available = false`; the fixture obtained consent, submitted credentials and received admin approval but did not enable availability. Approval sets `is_listed`, not `available`; the request function requires both visibility and availability, as intended for FR-15/FR-26. The function's recorded line 72 corresponds to the availability/visibility check. The fixture now sets `available = true` while acting as that pending applicant, using the existing client column grant and RLS policy, and raises if the update affects no row. No authorization rules, assertions, migrations, policies or database functions changed.
- Reviewed remaining fixture transitions for consent, availability, request ownership/status, case sharing/withdrawal, suspension, reinstatement and test-setting assignment; no further confirmed fixture changes were made. Static checks show 212 assertions, 53 SQLSTATE-aware `throws_ok` checks, explicit plan/finish/rollback and no setting read before assignment. The four migration hashes still match the deployed checkpoint; `git diff --check` passed. These are source checks; the corrected suite and its 118 previously unreached assertions require an owner-run third execution.
- Third runtime verification: saved `third_pgtap_output.txt` reports `All tests successful`, 212 tests, 59 wall-clock seconds and `Result: PASS`; the owner confirms native `pg_prove` exit code 0. PowerShell wrapped a pgTAP already-installed notice as `NativeCommandError`, but the TAP summary reports success. The saved post-test verification ends in `ROLLBACK` and matches the pre-test inventory: all 22 application tables and `auth.users` have zero rows; consent function fingerprint `a721bc9eb13339e3c7e3db8c2fc81a7e` is unchanged. The four local migration SHA-256 hashes match the deployed baseline. The six concurrency scenarios remain unexecuted.
- Next: owner review and explicit approval of persistent synthetic concurrency fixtures, synthetic administrator bootstrap, and any later cleanup. Prepare two independent database sessions and an optional read-only observer; verify each of the six lock orderings with fresh synthetic records. The disposable development database will contain committed synthetic rows after these checks; do not promise a zero-row restoration or delete/reset without separate authorization.

- 2026-12-16 cleanup preparation only: isolated development read-only inventory and guarded preview passed (native exit 0), with eight synthetic Auth users, 22 app tables, 22 notices, 12 audit events, six requests, four cases and two withdrawn shares. All 27 Auth tables were countable; only auth.users and 85 platform auth.schema_migrations rows were populated. Exact notification/audit/request/case IDs and whole-application-row fingerprints were captured in the local cleanup guard; the proposed single transaction obtains bounded locks, checks fixture shape and exact state, deletes in dependency order and asserts the zero baseline before commit. Catalog and migration baselines captured; server-reported lock privileges exist on 33 tables. A read-only negative test correctly rejected the then-nonempty database; at that checkpoint positive validation and destructive SQL were unexecuted and approval remained required. See the later cleanup entry and `supabase/tests/concurrency_cleanup_readiness.md`.


### 2026-12-20 discovery visual alignment follow-up

- Screen 15: the filter button opens a scrollable, dismissible sheet with existing city, maximum-fee and category filters, validation, reset and explicit apply. Cancelling discards draft edits. Experience, language, free-case, distance, ratings and saved-filter controls from the mockup are not represented as functioning controls: the current directory contract does not implement them. Distance and ranking rules remain unresolved.
- Screens 14 and 17: added the referenced Citizen navigation with Lawyers active; Rights, Emergency and History remain disabled until their routes exist. Bundled Inter, Plus Jakarta Sans and Noto Nastaliq Urdu with their OFL licenses. Portfolio displays separate experience and consultation metric cards; case counts remain hidden under the approved MVP decision.
- On the connected Android phone, an isolated offline synthetic review package (no INTERNET permission) showed the category filter apply, forward pagination from the first 20 results to synthetic result 21, the Urdu RTL dark discovery screen and Urdu dark filter sheet, and the English portfolio metrics. Screenshots are in the ignored simulated-discovery evidence directory. City and fee submission, reverse paging, the final singular wording correction, and the final metric styling in Urdu were not independently rechecked on the phone. No hosted records or existing app data were changed.
- `flutter analyze --no-pub` passed with zero issues; `flutter test --no-pub --dart-define-from-file=supabase.local.json` passed all 154 tests (exit 0). The fake-backed widget test covers fee validation, cancelled filter edits, category application, paging and Urdu RTL/dark navigation labels. No live Data API or cross-account verification was performed. Phone-sharing withdrawal discoverability, distance/ranking rules and live multi-account checks remain open. Full visual parity with every Screen 15 control is not claimed while the unsupported controls remain deferred.


### 2026-12-20 Screen 15 contract review and phone follow-up

- FR-31 specifies experience, distance, fee, category, language, free cases and availability; PRD priorities classify filters beyond distance and fee as could-have. Ratings are expressly deferred and hidden. Saved filters and a matching count appear in the mockup but are not specified as required features.
- Current query filters name, exact city, one category and maximum fee, and always requires listed/available lawyers; it orders by name and ID. Experience, language, free-case and distance filter parameters are absent. Experience and pro-bono fields and the lawyer-language relation already exist under directory read policies; a future change may apply those predicates server-side before pagination without necessarily changing schema. Multi-range boundaries and language selection semantics need definition.
- Distance and sorting need an owner-approved location/fallback policy, lawful candidate retrieval and a way to paginate without uploading or storing citizen GPS. Available-now off conflicts with FR-15's available-only listing and needs a product decision. Rating remains deferred; no ranking, rating, saved-filter or database implementation was added. Phone-sharing withdrawal discoverability and live multi-account verification remain open.
- Connected Android offline synthetic review (separate no-INTERNET package): page two showed synthetic lawyers 22 and 23 and Previous page; tapping it returned to synthetic lawyer 01 on page one. The portfolio metric displayed `1 year`; the directory card still displayed `Experience: 1 years`, so that separate singular defect remains open. The installed review APK included the current plural-localization fix; no hosted records, app account data or source code were changed for these checks. Screenshot stored in the ignored simulated-discovery evidence directory.


### 2026-12-20 directory wording and Screen 15 decisions

- Fixed the English directory-card experience wording with localized plural rules. The fake-backed card test verifies 0 years, 1 year and 2 years; Urdu wording is unchanged. `flutter gen-l10n`, `flutter test --no-pub test/features/discovery` (16 passed) and `flutter analyze --no-pub` (zero issues) passed. The fixed directory card was not rechecked on a phone in this slice. No discovery query, hosted data or migrations changed.
- Pending owner decisions (proposals, not implemented): define non-overlapping experience ranges and the 20+ case; choose single or multiple languages and, if multiple, any-versus-all matching; make free-cases-only a boolean constraint when enabled and unrestricted when disabled; reconcile the availability switch with FR-15's available-only discovery; define a fee slider maximum, step, unlimited behavior and handling of fees above the maximum.
- Distance requires an approved origin (transient device location or chosen city), an authoritative offline city-centre source and missing-city behavior, and agreed straight-line/radius, sorting, tie-breaking and unknown-distance rules. No Citizen GPS coordinates may be uploaded or stored. Correct filtering and pagination must be designed together so eligible results are not lost. Ranking, phone-sharing withdrawal discoverability and live multi-account verification remain separate open items.


### 2026-12-20 approved discovery filter implementation

- Owner approved and local UI/query now support multiple non-overlapping experience ranges (under 1, 1-4, 5-9, 10-14, 15-19, 20+), multiple languages with any-selected matching, and free-cases-only. Results remain listed and available only; no availability switch. Category, fee, name and city filters remain supported. Applying resets pagination; paging retains selected filters; reset clears them; cancelled sheet edits are discarded. English/Urdu controls are available, with RTL/dark widget coverage.
- Data adapter constructs fixed-value experience predicates and an aliased inner language match before range pagination while separately selecting all visible language rows. It uses existing public tables and RLS; no database or migration changes. Repository tests inspect generated HTTP requests and lookahead/pagination, not a real PostgREST server; live Data API semantics and multi-account behavior remain unverified.
- `flutter gen-l10n` passed; `flutter analyze --no-pub` passed with zero issues; `flutter test --no-pub test/features/discovery` passed 20 tests; the complete `flutter test --no-pub --dart-define-from-file=supabase.local.json` suite passed 159 tests. No physical-device or hosted database test was performed for these new filters.
- Fee slider is deferred pending a data-informed maximum and step. Distance remains deferred pending location source, city fallback, calculation, radius and sorting approval, with no Citizen GPS upload or storage. Ratings/ranking, phone-sharing withdrawal discoverability and live multi-account verification remain separate open items.


### 2026-12-20 discovery filters: phone and Data API verification

- Connected Android physical review used the separate `com.huzaifawaheed.haqsathi.discoveryreview` offline synthetic app, whose APK manifest has no INTERNET permission. The ignored review fixture was updated locally to model 90 synthetic lawyers and the three new predicates; it is a fake repository and does not prove server behavior. The existing development app and account data were not modified.
- In English, selected under-one and 5-9-year ranges, English plus Urdu, and free-cases-only. The first results included an English-only zero-year lawyer and an Urdu-only seven-year lawyer, both free-case eligible; page one ended with synthetic 55/56 and page two began with 61, consistent with the fixture's 30 combined matches. On page two, reopening filters showed both ranges, both languages and the free-case switch still selected. Toggling the 1-4 range and closing without applying left it unselected on reopening. Reset cleared both selected languages and the free-case switch; after applying, the previously excluded two-year Pashto synthetic lawyer appeared. The Urdu/RTL dark sheet showed both ranges, both languages and the switch selected, and applying displayed the expected synthetic English-only and Urdu-only matches. Screenshots are in the ignored `local-evidence/device-review-2026-12/simulated-discovery/` folder.
- Issue observed: the existing lawyer-card language display renders the Pashto code `ps` literally instead of the localized Pashto name; the filter chip itself is localized. This is a presentation follow-up; no application code changed during verification.
- Read-only anonymous publishable-key GET requests were made only to the explicitly verified isolated development URL. Baseline, multiple-experience, multiple-language aliased join, free-case and combined filter queries each returned HTTP 200 with zero rows. Thus the empty responses demonstrate request acceptance, not matching, pagination correctness or authenticated-user behavior. Live filtering is blocked by unavailable visible suitable data; real JWT, cross-account and populated Data API verification remain unverified. No hosted records were created or modified.
- Four migration hashes match the foundation baseline. No Flutter tests were run in this verification slice. Distance, ranking, fee-slider rules and consultation phone-sharing withdrawal discoverability remain open.


### 2026-12-20 discovery card Pashto label

- Directory cards now map the existing `ps` language code to the already localized Pashto name; unknown codes retain their previous fallback. A fake-backed widget regression checks English and Urdu labels and the unknown-code fallback. `flutter test --no-pub test/features/discovery` passed 21 tests; `flutter analyze --no-pub` reported no issues.
- Rebuilt and updated only the separate no-INTERNET synthetic Android review package. On the connected phone, synthetic cards showed `Languages: Pashto` in English and the localized Pashto name in Urdu; screenshots are in the ignored simulated-discovery evidence directory. No hosted operation occurred. Earlier development Data API requests returned zero rows, so populated live filtering and authenticated multi-account verification remain unverified.


### 2026-12-20 portfolio Pashto label

- The portfolio maps `ps` to the existing localized Pashto label, preserving unknown-code fallback. A fake-backed widget regression verified English, Urdu and an unknown code. `flutter test --no-pub test/features/discovery` passed 22 tests and `flutter analyze --no-pub` reported no issues.
- A separately installed, no-INTERNET synthetic review APK showed the portfolio language as `Pashto` in English and the localized Pashto label in Urdu on the connected phone. Screenshots are in the ignored simulated-discovery evidence folder. No hosted operation occurred; populated live Data API matching and authenticated multi-account verification remain unverified.


### 2026-12-20 fee, distance and offline city-centre research (pending approval)

- Fee proposal remains unapproved and the slider deferred until representative lawyer fee data exists: minimum PKR 0; propose a PKR 500 step only provisionally; maximum to be selected from representative data; Any fee by default, retaining exact maximum-fee input. The sample PKR 2,000 in Screen 15 and test fees are illustrative, not a market distribution.
- Distance proposal remains unapproved: allow a transient on-device GPS origin or chosen city; consider 5/10/25 km and Any, straight-line calculations, nearest-first with stable tie-break, explicit unknown handling, and a reviewed city-centre fallback when a lawyer has not shared an office pin. Citizen GPS must never be uploaded, stored or logged. A locally resolved city or pin is approximate, not an exact office address. Exact filtering and ordering must occur before pagination; a bounded complete candidate set or other reviewed architecture is required, accounting for server limits and changing records. Server-side exact GPS sorting would violate the current no-upload rule.
- The design illustrates Peshawar, Islamabad, Lahore and Karachi; these are examples, not an approved exhaustive catalogue. Lawyer/citizen city is currently free text, and coverage, ambiguous names, aliases, Urdu names and unmapped cities require explicit review.
- GeoNames gazetteer: a freely downloadable country extract with PPL feature types, coordinates and alternate-name files; the gazetteer readme specifies CC BY 4.0 and as-is accuracy (https://download.geonames.org/export/dump/readme.txt). Separate official GeoNames pages for the four example cities were located; that does not verify every city or make a point an authoritative centre. GeoNames postal-code files are a separate dataset and their separate licence must not be conflated.
- SimpleMaps Pakistan free subset: provider describes 18 prominent cities as MIT-licensed and offers CSV/JSON (https://simplemaps.com/data/pk-cities/). That count is too small to establish nationwide coverage; the individual four-city list and relevant redistribution terms were not independently checked. Do not assume the separate commercial/full dataset shares those terms.
- Natural Earth 1:10m populated places: public-domain source (https://www.naturalearthdata.com/about/terms-of-use/) containing major cities and a sample of smaller towns (https://www.naturalearthdata.com/downloads/10m-cultural-vectors/10m-populated-places/). It is a cartographic dataset and was not verified for all example cities or smaller locations; its selection and point precision may be unsuitable for nationwide radius filtering.
- OpenStreetMap: downloadable community place data under ODbL with attribution and potential share-alike obligations (https://www.openstreetmap.org/copyright); coverage and quality vary by place and any extraction/distribution needs licence review. No dataset comparison here establishes survey accuracy or validates the exact intended city centres.
- Preliminary recommendation only: evaluate a versioned, locally bundled GeoNames-derived Pakistan populated-place subset; retain source version, attribution/CC BY notice, transformations, reviewed bilingual aliases and stable IDs. Check coverage against the eventual approved city list and manually validate representative points; show unmapped/ambiguous as unknown rather than guessing. Compare licence obligations and corrections before approval. No external dataset was downloaded, imported or bundled, and no app code, design, hosted data or GPS data was changed. Prior live discovery queries returned zero visible rows; populated live matching remains unverified.


### 2026-12-21 Pakistan offline populated-place candidate (not app-connected)

- Prepared `content/geonames_pk_candidate/` from the GeoNames Pakistan gazetteer and alternate-name archives downloaded 2026-12-20. The versioned research snapshot contains 150,427 class-P PK records across all seven admin1 codes present in that source plus two records without admin1; its compressed size is 4,389,470 bytes (42,005,209 uncompressed). Source/download hashes, CC BY 4.0 attribution and modifications, feature-type counts and reproduction instructions are in the candidate README. This is not proof of complete Pakistan coverage or geographical accuracy.
- 11,694 records have an English-tagged source alias and 678 an Urdu-tagged source alias; 11,691 and 672 respectively have a non-historical, non-ended tagged alias. Most aliases have not received independent or expert review. Eight aliases for four design-example places were cross-checked against the source only; linguistic approval and independent coordinate validation remain outstanding. Abandoned, destroyed, neighbourhood and other source types are retained for collision detection, not approved as city centres.
- The separate Python review prototype only returns an ID for an exact, source-checked eligible alias with one matching source record; missing, unreviewed and ambiguous names return unavailable. It rejects the English Islamabad and Lahore examples because they collide in the snapshot. The prototype is not connected to the app and does not show or compute actual distances. Any future UI must show unavailable on no confident match and must never upload or store Citizen GPS.
- Local verification: four Python candidate tests passed, including unique IDs/range checks, source-alias checks and ambiguity rejection; independently regenerated gzip hash matched the candidate. Candidate text whitespace and `git diff --check` passed (Git emitted line-ending notices); all four database migration hashes matched. No Flutter tests, phone review, database writes or hosted operations were performed. Fee slider, distance architecture/rules and populated live discovery matching remain unverified/deferred.


### 2026-12-21 compact GeoNames lookup review

- Prepared a separate Python/SQLite review prototype that streams the unchanged 150,427-place snapshot into an indexed 14,065,664-byte local database; indexed name checks avoid loading the 42,005,209-byte uncompressed snapshot into app memory. No mobile memory or performance measurement has been made. The SQLite output is in ignored build/, is not bundled, and can be regenerated; the original snapshot and CC BY attribution remain unchanged.
- `COLLISIONS.md` records all 54 Islamabad and two Lahore source matches, with feature and administrative codes. Automatic lookup fails closed on any collision. A proposed explicit-ID choice requires the exact name/ID pair to appear in the four-city source-checked English/Urdu overlay; no unreviewed alias, feature rank or population automatically selects a city. The future user-selection flow and independent linguistic/geographic review remain unapproved. Missing or ambiguous input remains unavailable.
- `python content/geonames_pk_candidate/test_compact_lookup.py -v`: three tests passed for nationwide row count/index use, collisions, explicit reviewed selection, four English/Urdu pairs and unknown names. The snapshot SHA-256 remains `73b9b293500017582cf079f07bd28f084820c2763e3ecaf02c295431b5e3a26f`. No Flutter integration, Citizen GPS, hosted data, migrations or app design changed; live populated discovery matching remains unverified.


### 2026-12-21 GeoNames Android benchmark

- A separate no-Internet/no-location native debug benchmark ran on Xiaomi 23129RN51X, Android 16, armeabi-v7a. APK 6,283,676 bytes; bundled SQLite compressed 6,271,374 bytes and extracted 14,065,664 bytes. First asset copy 285.840 ms and database open 7.784 ms; launch-only cold baseline 783 ms excludes database and workloads. The native benchmark is not Flutter integration.
- Indexed lookups rejected ambiguous Islamabad/Lahore, unknown and uniquely unreviewed names; explicit matching source-checked IDs succeeded and an incorrect ID failed. One-device per-case first and 500-repeat latency statistics, process VmHWM/PSS, methodology and limitations are recorded in `content/geonames_pk_candidate/README.md`; raw tagged logs and native harness are in ignored build/. The full workload launch time includes thousands of synchronous queries and is not normal startup time.
- Installed SQLite SHA-256 matched the local index; original snapshot hash unchanged. No Citizen GPS, hosted operation, migration or production app integration was used. The benchmark uses ASCII examples and is not Unicode case-fold parity validation. Populated live discovery matching remains unverified.


### 2026-12-21 city lookup Unicode review and integration gate

- Added and ran Python SQLite prototype checks for Urdu source-checked aliases, full-width Latin NFKC normalization, Urdu/Arabic character distinctions, zero-width-joiner variants and ambiguous Lahore with/without explicit source-checked ID. `python content/geonames_pk_candidate/test_compact_lookup.py -v` and `test_candidate.py -v` each passed four tests. The original snapshot SHA-256 is unchanged.
- A local desktop Java probe showed NFKC plus Java lowercase differs from Python NFKC plus case-folding (e.g. sharp-s), so the existing Android benchmark normalization is not sufficient for safe production matching. The four bilingual city aliases are GeoNames source-cross-checked only, not independently linguistically or geographically reviewed. Local city integration must not represent them as approved or show distances while these gates remain unresolved.
- Android native benchmark asset occupied 6,271,374 bytes compressed in its standalone APK and 14,065,664 bytes extracted; its 35,759 KB PSS sample and 112,388 KB process VmHWM are whole native benchmark-process figures, not Flutter memory deltas. Flutter app size and memory impact remain unmeasured. No Citizen GPS, hosted operations, or migrations were used.


### 2026-12-21 provisional local city preview

- Owner approved the four GeoNames source-cross-checked aliases as clearly labelled provisional choices for local preparation only. Screen 15 now contains a separate local preview: exact English or Urdu aliases only, explicit choice including collisions, generic unknown/error/retry states, and distance always unavailable. Selection is transient and does not alter the existing directory query, request a location, or transmit or store Citizen GPS. Closing the sheet discards it. The existing city-text search and its existing pagination are unchanged; no distance filter, sort or distance pagination was added.
- Android uses a read-only SQLite copy in app cache on a background worker and the source-checked alias overlay; only these four exact aliases are offered, with no fuzzy matching or Java/Python case-fold equivalence assumed. This is provisional, not a nationwide reviewed list or approval of coordinate accuracy. Unsupported platforms safely show lookup unavailable. GeoNames CC BY attribution is shown in the preview.
- Python candidate and compact-lookup suites passed four tests each, including Urdu, NFKC, script differences and ambiguous Lahore. Desktop Java lowercase differed from Python case-folding for sharp-s; the app deliberately fails closed rather than applying that Java normalization. Flutter `flutter analyze --no-pub` passed; 26 discovery tests passed after the final Dart change. The complete Flutter suite passed 165 tests after the final local-preview and Android overlay changes.
- A separate offline synthetic Android APK exercised the native lookup: Lahore showed an ambiguity warning and required explicit selection, after which distance stayed unavailable; an unknown name returned unavailable. The final offline synthetic Android build, with the bundled JSON overlay, again showed the Lahore ambiguity warning, required explicit selection and kept distance unavailable. The review package had no Internet or location permission. Urdu/RTL selection was tested with a fake widget and Urdu SQLite aliases in Python, not as a real Android native-channel Urdu input.
- Flutter debug APK inspection showed the SQLite asset at approximately 6,804,151 compressed bytes and 14,065,664 bytes extracted into app cache; the final debug APK size was 207,068,182 bytes; the alias overlay added 385 compressed bytes, not an incremental release-size comparison. Flutter process memory impact remains unmeasured. Earlier native debug PSS/VmHWM figures cover a separate whole process and are not Flutter memory estimates. Live populated Data API matching, independently reviewed city aliases and coordinates, distance source/radius/sort rules and complete mobile Unicode support remain open.
# Current progress chart — 2026-12-21

This chart summarizes the current checkpoint; detailed historical evidence below remains intact. “Unverified” is not a pass. The latest owner instruction supersedes the earlier deferred-testing workflow: complete and verify one section before starting another.

| Feature or requirement | Status and evidence | Next action |
| --- | --- | --- |
| Database foundation and RLS | Development foundation completed; previously recorded 212 pgTAP assertions and six concurrency scenarios passed. | Retain evidence; separately authorize any future backend changes. |
| Authentication and consent (FR-1–2) | Google sign-in, consent and session restoration previously observed on the device; fake-backed tests pass. Live duplicate-attempt prevention and Facebook remain unverified; phone OTP deferred. | Plan separately authorized provider/device checks; obtain reviewed Urdu consent before release. |
| Citizen profile and settings (FR-3, 5, 35) | Profile fields implemented; controlled city and private-contact save/restoration previously recorded. Language, dark mode and text-size preference persistence and a confirmed question-history-only deletion flow are implemented but untested. Activity summary and live cross-account isolation remain unverified. | Complete activity summary where supported; test persisted preferences, deletion failures, account switching and isolated cross-account behavior during the final verification phase. |
| Lawyer application and administrator review (FR-27, 38) | Local applicant and admin review implemented and fake-tested; D2 accepted with limits. Rollback-wrapped server-contract tests passed previously; real app/Data API and cross-account end-to-end remain unverified. Applicant details are limited by the existing contract. | Plan authorized isolated live verification and resolve missing detail contracts before expanding UI. |
| Lawyer profile, availability and office (FR-4, 26, 33) | Public directory/portfolio reads exist; complete lawyer editing, availability and office workflows remain outstanding. | Review contracts and approve the next bounded increment; do not invent office location. |
| Discovery and portfolio (FR-15, 30–32) | Local search, filters, pagination and portfolio implemented; fake-backed suite passes. Phone synthetic checks previously covered filters and layouts. This run confirmed the Lahore collision warning and one experience checkbox only; other filter interactions were not repeated. Live Data API previously returned zero directory rows; populated matching remains unverified. | Arrange authorized populated synthetic Data API verification; repeat outstanding phone combinations as needed. Ranking and ratings need approved rules. |
| City preview and distance (FR-15, 31–33) | Four source-checked aliases offered as provisional, explicit local choices; distance remains unavailable. Phone showed Lahore ambiguity; Urdu native-channel input and Flutter memory impact remain unverified. | Obtain independent alias/coordinate review and approve source, fallback, radius, sorting and unknown-distance rules before distance filtering or distance pagination. Never upload or store Citizen GPS. |
| Fee slider (FR-31) | Deferred; representative lawyer fee data and maximum/step decision absent. | Review representative data and obtain owner decision. |
| Consultation, contact sharing and reports (FR-16–19, 34) | Backend contracts exist; app workflows remain incomplete. Phone-sharing withdrawal discoverability remains an open contract/design gate. | Resolve withdrawal discoverability before implementing the affected flow; plan privacy and cross-account tests. |
| Cases, sharing, reminders and earnings (FR-20–25) | Database foundation exists; app screens and integration remain outstanding. Voice-note storage deferred. | Resolve case-sharing lifecycle/discoverability gate; implement approved increments and test private-data isolation. |
| Rights, content and emergency (FR-6–14) | Not complete; legal source material and summaries require qualified review, and helplines need official verification. Optional AI deferred. | Review sources and product scope before publishing or implementing dependent content. |
| Administration and audit (FR-28–29, 37, 39–40) | Review queue implemented; suspension/report UI, overview, content management and activity log remain incomplete or unverified. | Review available server contracts and implement only separately approved slices. |
| Unfinished screen states and release readiness (FR-36) | Loading/error states have fake coverage for implemented slices; remaining screens, offline/location-off states, populated-data paths and real multi-account journeys are not comprehensively verified. | Track each screen as implemented and test with isolated data; decide release identity and live provider configuration separately. |

Current verification: `flutter analyze --no-pub` passed with no issues; `flutter test --no-pub --dart-define-from-file=supabase.local.json --reporter expanded` passed 165 tests; `flutter build apk --debug --no-pub --dart-define-from-file=supabase.local.json` passed. On the connected phone the separate synthetic review app displayed the Lahore ambiguity warning and an experience checkbox changed to checked. These limited observations do not establish all filters, languages or device states. No live Data API test or hosted write was performed in this verification.

Subsequent implementation: profile language and dark-mode controls were added after the above verification. Their preferences are session-only, and they have not been analyzed, built, tested or reviewed on a device. The earlier results do not validate this change. Comprehensive verification remains pending the end of the implementation phase per owner instruction. Distance source, fallback, radius, sort and unknown-distance rules; fee-slider maximum and step; and privacy withdrawal discoverability remain unresolved gates.

Further implementation: Screen 16 now offers normal/large text using the device text scaler, with English and Urdu localization generated from ARB files. Language, theme and text size currently last only for the app session; persistent preferences remain required by USER_FLOWS.md. No tests, analysis, build or device checks were run for this change. The history screen combines questions, consultation requests and shared cases, while the existing direct deletion grant covers only question history: the scope and safe semantics of “Delete my history” need resolution before exposing a destructive control.

Latest owner decision supersedes the history-deletion uncertainty above: deletion covers saved questions only, never consultation requests or shared cases. Implemented a confirmation dialog and a session-bound, owner-filtered question-history deletion adapter, with duplicate-action protection and an unconfirmed result for zero rows or errors. Added device-local SharedPreferences storage for language, theme and text size; writes are serialized and restoration cannot overwrite a newer selection. Storage errors retain the current in-memory preference but persistence is not guaranteed. Localization generation and Dart formatting completed. No tests, analysis, build, device review or hosted writes were performed; the new behavior and earlier screen work remain unverified. Other planned screens and the distance, fee-slider and privacy contract gates remain open.

- 2026-12-21 feature-screen slice (status updated 2026-12-23: all committed. S07 Ask Rights and the S21, S22 and S24 widgets `08144d3`, S08 `be2cd11`, S05 `4e45432`, S11 `5e2ad35`, S13 `26f29cb`, S19 `ae18626`, S25 `772618f`): built S07 Ask Rights (search, article-number chips, EN/UR summaries, article sheet, S23 loading copy, empty and error states, draft banner) from the draft JSON copied to `assets/content/articles_draft_UNREVIEWED.json`; S08 Emergency Guide (design steps, what-to-do checklist, saved emergency contact, pre-filled SMS, helplines marked unverified, GPS pin not connected); S05 Earnings, S11 Admin Overview, S13 Reports, S19 New Case, S25 Request Sent and reusable S21/S22/S24 widgets. Repository contracts for earnings, report moderation and case creation are placeholders that fail with "not connected"; no fabricated figures. Host analyze reports no errors or warnings; `flutter test` passed 181 tests. The 2026-12-21 device checks were performed before the 2026-12-22 Screen 1 approval. Open decisions: draft JSON is bundled as an asset, which conflicts with AGENTS.md's no-bundling rule for unapproved legal content and must be removed or gated before release; S25 is not yet reached from the request form; S22/S24 have no caller yet; Urdu text for new screens is unreviewed.
- 2026-12-21 feature-screen wiring and tests (status updated 2026-12-23: all committed. Ask Rights `08144d3`, the Admin Overview button `26a44c0`, `+ New Case` on Cases `1d40feb`, the Request Sent navigation `772618f`, and Reports & Content from the Admin Overview `5e2ad35`): entry points added: Admin Overview button on the account screen (`lib/features/account/presentation/account_screen.dart:117`, admin-only), `+ New Case` on the lawyer Cases screen (`lib/features/lawyer_profile/presentation/lawyer_work_screen.dart:68`), Request Sent navigation after a successful consultation request (`lib/features/discovery/presentation/consultation_request_screen.dart:179`, inline "Request sent" kept as fallback), and Reports & Content opened from the Admin Overview Reports segment (`lib/features/admin/presentation/admin_overview_screen.dart:279`). The draft legal JSON is read only in debug builds (`kDebugMode` gate in `draft_rights_content_repository.dart`); the asset is still bundled in every build because pubspec cannot condition it, so release builds still need a flavor or removal. Draft banner shown on Ask Rights and Emergency Guide. Widget tests for each new screen cover loading, empty, error and success with fake repositories. `flutter test` passed 227 tests; `flutter analyze` reports 0 errors and 0 warnings (17 pre-existing info lints). Device run on 23129RN51X (debug): Ask Rights (S07, incl. empty state S21), Emergency Guide (S08) reached and captured in `build/design_audit/`. Not reached on device: Earnings (S05), Admin Overview (S11), Reports & Content (S13), New Case (S19), Request Sent (S25); the signed-in account is citizen-only, and sending a real consultation request needs owner approval. Open: Request Sent does not show the lawyer name (route passes purpose only); New Case lacks court, fee, reminder and voice-note fields; Urdu copy on new screens is unreviewed; new strings still use inline bilingual text rather than ARB.

### 2026-12-22 Screen 11 Request Sent: built and committed

- **Status:** Built and tested. Committed after owner approval. Changed files: `lib/features/discovery/presentation/request_sent_screen.dart` (untracked), `lib/features/discovery/presentation/consultation_request_screen.dart` (form navigates on success and passes the name), `lib/features/discovery/presentation/lawyer_portfolio_screen.dart` (passes the public display name), `lib/app/router/app_router.dart` (the `/citizen/request-sent` route and the name query), `test/features/discovery/request_sent_screen_test.dart` (untracked) and this entry.
- **Commit:** the route registration, the form's navigation, and the portfolio name hand-off are one commit. The commit holds only the Screen 11 lines of the three shared files, built from HEAD. The formatting reflow followed as `36a60de` and the route reordering as `7db91ec`. The retry and uncertain-submit logic is in the committed code too, but no commit of its own was found for it.
- **Changes:** the purpose label maps `legal_issue` (the backend value) to "Legal issue". The old `legal` value was never sent, so a legal-issue request used to show "Consultation". The lawyer's public display name is passed through the route as plain text (`?lawyer=`), trimmed, and falls back to "The lawyer" when blank or missing. The screen uses the branded top bar and the "Request Sent" heading. The button reads "Back to lawyers". The Lawyers tab stays selected. The "Sent" status row is kept.
- **Unreviewed Urdu:** no new Urdu text. The existing Urdu labels are kept.
- **Formatting:** `dart format` changed one file, `lawyer_portfolio_screen.dart`. It reflowed the child text of the Send Request and Report Lawyer buttons. The change is formatting only and was committed as `36a60de`.
- **Tests:** the purpose test sends `legal_issue`. New tests: a legal-issue request shows "Legal issue" and not "Consultation", and a blank name falls back to "The lawyer". The back-button test now reads "Back to lawyers". Two navigation tests in `test/features/discovery/request_sent_navigation_test.dart` (untracked) cover the form's success navigation, with a fake consultation repository, and the portfolio's `?lawyer=` hand-off. The test harness stubs now show the full URI, including the query, and cover the request-sent and nested request routes (`test/support/feature_test_harness.dart`).
- **Verification:** `flutter analyze` 0 errors, 0 warnings, 13 info lints (pre-existing, none in these files); `flutter test` 261 passed, 1 skipped (pre-existing), 0 failed.
- **Widget renders:** `build/design_audit/widget_check/screen_11/` (English and Urdu, light and dark: 4 PNGs), synthetic lawyer name only. English light checked by eye. Not captured on the phone. No hosted write was made.

### 2026-12-22 Screen 10 Profile and Settings: built and committed

- **Status:** Built and tested. Committed after owner approval (the navigation change is a separate commit before it). Changed files: `lib/features/profile/presentation/citizen_profile_screen.dart`, `lib/features/discovery/presentation/discovery_style.dart` (the citizen bottom bar can show no selected tab), `lib/l10n/app_en.arb`, `lib/l10n/app_ur.arb`, the regenerated `lib/l10n/generated/*` files, `test/features/profile/citizen_profile_screen_test.dart`, `test/features/profile/settings_history_test.dart` and this entry.
- **Changes:** branded top bar with the "Profile & Settings" heading and the back button (the screen is reached from Account). Citizen bottom navigation with no tab selected. "Family Alert" row marked "Not connected yet". Identity line: "Signed in with Google" for Google, "Signed in with Facebook" for Facebook, nothing for any other provider. Helper line under the phone field: "Shared with a lawyer only after they accept." Static storage line: "Stored: your questions and lawyer requests. Not stored: your location." Save button uses the palette green (`HaqPalette.green`, #134E3A light and #67C49E dark, the same values as before). Sign out kept.
- **Not changed:** the two-step save and all save paths. "Delete question history" keeps its label and only deletes question history. The emergency contact relationship label is left out.
- **Screen-reader gap:** `NavigationBar` needs an index in range, so the bar passes index 0 and removes the selected look (transparent indicator, matching icon and label colours). Screen readers still announce the first tab as selected. This is a known gap; the no-selection bar needs a custom bar to fix it.
- **Unreviewed Urdu:** new labels are my translations: "پروفائل اور ترتیبات", "گوگل کے ذریعے سائن ان", "فیس بک کے ذریعے سائن ان", "فیملی الرٹ", "صرف وکیل کے قبول کرنے کے بعد ہی ان کے ساتھ شیئر ہوگا۔", "محفوظ: آپ کے سوالات اور وکیل کی درخواستیں۔ محفوظ نہیں: آپ کا مقام۔". They need review.
- **Test changes:** the "Google account" expectations now read "Signed in with Google". The delete-confirmation test now scrolls to the button with `dragUntilVisible`, because the fixed bottom bar covers the bottom of the list. The account-switch step asserted "My Profile", which was the old page title; it now asserts "Profile & Settings". Two new tests cover the heading, navigation, Family Alert and the storage line, and the phone helper.
- **Verification:** `dart format` on the changed files (1 changed, 3 already formatted); `flutter analyze` 0 errors, 0 warnings, 13 info lints (none in the Screen 10 files); `flutter test` 259 passed, 1 skipped (pre-existing), 0 failed. Profile folder: 36 passed. The Facebook identity line is covered by code only: no test, because the fake sessions cannot set a Facebook identity.
- **Widget renders:** `build/design_audit/widget_check/screen_10/` (English and Urdu, light and dark: 4 PNGs), synthetic profile only. English light and Urdu light checked by eye. Not captured on the phone. No hosted write was made.

### 2026-12-22 Screen 9 Reports and Content: built and committed as `4612087` and `26f29cb`

- **Status:** Built and tested. Committed in two commits: (1) `4612087`, "Move admin activity list out of Admin Overview": `lib/features/admin/presentation/admin_overview_screen.dart` and the new `lib/features/admin/presentation/admin_activity_list.dart`, which the overview needs to compile. (2) `26f29cb`, "Screen 9: Reports and Content": `lib/app/widgets/entry_header.dart` (the `open` and `closed` tokens only), `lib/features/admin/domain/report_moderation.dart`, `lib/features/admin/data/report_moderation_repository.dart`, `lib/features/admin/presentation/admin_reports_screen.dart`, `test/features/admin/admin_reports_screen_test.dart`, `test/features/admin/report_moderation_test.dart`, the `/admin/reports` import and route in `lib/app/router/app_router.dart`, and this entry.
- **Changes:** branded top bar with the "Reports & Content" heading. Reports are grouped into "open" and "Closed reports". Lawyer names show "Not connected yet" because the reports table has no name column. The bottom sheet keeps Suspend Lawyer and Dismiss. Both need a reason of 1 to 1000 characters after trimming (the same rule as the server) and stay disabled until it is valid. Closed reports show no actions. Each action confirms, then calls `resolve`, which maps to `admin_resolve_report` with `suspend` or `dismiss`. `admin_suspend_lawyer` is not called. The repository is a stub, so tapping an action shows "This action is not connected yet." Recent activity reuses the Screen 8 list. "Article summary audit" and "Helplines" show "Not connected yet". The footer reads "Every action is added to the audit log." and the "Admin Overview" link is kept.
- **Chosen value, not from the design:** the dark-mode open colour (#E8A33D) is a value I chose, because the design has no dark variant for the open status. Review it on the phone before release. Light is #B26A00 from the design. Closed uses `HaqPalette.closed` (light #5F6B66, dark #9BB0A5). Action taken uses `HaqPalette.urgentRed`.
- **Shared activity list:** the recent activity list moved from `admin_overview_screen.dart` into `admin_activity_list.dart` and is now shared by Screen 8 and Screen 9. Its behaviour is unchanged.
- **Routes:** the "Admin Overview" link on this screen goes to the `/admin/overview` route, which was committed after this screen, as `5b1224b`.
- **Unreviewed Urdu:** new labels are my translations (for example "بند رپورٹس", "کھلی رپورٹس", "اس کارروائی کی وجہ", "یہ رپورٹ بند ہو چکی ہے۔"). They need review.
- **Verification:** `dart format` on the changed files (0 changed); `flutter analyze` 0 errors, 0 warnings, 13 info lints (none in the Screen 9 files); `flutter test` 257 passed, 1 skipped (pre-existing), 0 failed. Reports test file: 12 tests. Reason-rule test file: 6 tests. Admin folder: 42 passed.
- **Widget renders:** `build/design_audit/widget_check/screen_09/` (English and Urdu, light and dark: 4 PNGs), synthetic fakes only. Not captured on the phone. No action was sent to any backend.
- **Not shown, no data:** the design's sample lawyer names, the "Report rules" block (three or more reports flag a lawyer), and the audit summary counts. The design's sample figures are not used.

### 2026-12-22 Full check

- **Scope:** owner-requested end-to-end check: baseline, fixes, design check against `design/haqsathi_design_reference_final.html` (its 25 phone frames, numbered S01 to S25 in page order) and a phone check. The phone's saved session was used, so no sign-in was needed. No hosted write was made and no form was submitted.
- **Before (HEAD `50be00b`, tree clean):** `flutter analyze` No issues found. `flutter test` 294 passed, 1 skipped (the development pin check, which needs the ignored dart-define file), 0 failed. `dart format --output=none --set-exit-if-changed .` stopped with a path error inside generated output (`build/admin_synthetic_project/build/...`, a path too long for Windows) before it checked any source; run over the 144 tracked Dart files it reports 0 to change.
- **After:** `flutter analyze` No issues found. `flutter test` 294 passed, 1 skipped, 0 failed. `dart format` on the changed files: 0 changed.
- **Failures:** none at the baseline. One test was changed after a fix: `test/features/discovery/request_sent_navigation_test.dart` tapped the first "Send Request" text, which is now the new heading row, so the send never ran. The test now taps the button itself. The test was wrong to rely on the first match; the screen behaves the same.
- **Commits:** `275011c` Send Request and Report Lawyer: branded top bar and heading row (with the test change); `4ec6da0` License Review: branded top bar and heading row; `eab4c16` Sign in: branded top bar; `206684d` Theme: design green as primary colour and design page backgrounds; then this entry.
- **Theme colours (`206684d`):** `ColorScheme.fromSeed` gave a lighter green than haq-green, so default buttons and links did not match the palette. The primary colour is now #134E3A in light and #67C49E in dark, the HaqPalette values that approved screens already set by hand. Page backgrounds are haq-bg #F5F7F5 and haq-bgDark #0C1411. This changes default buttons on every screen. The design keeps its buttons #134E3A in dark mode too; dark uses #67C49E here to match the approved Profile Save button. Card surfaces still come from the seed (a light mint tint where the design has white cards) and were not changed.
- **Quarantined:** none. See "Design check" below for the three screens with no frame, which were kept.
- **Design match table:** "Match" means the frame's top bar, heading, layout and navigation, with only the differences approved in that screen's slice. Lawyer and admin rows rest on their slice renders and this session's code check, not on the phone.

| Screen | Frame | Result | Reason |
|---|---|---|---|
| `rights/presentation/ask_rights_screen.dart` | S07, S22 | Match | Branded bar, Ask Rights heading, Rights tab; draft banner and Find a lawyer button as approved (Screens 1 and 13). |
| `emergency/presentation/emergency_guide_screen.dart` | S08 | Match | Red Arrest Guide bar with the SOS pill, Emergency tab; steps as approved (Screen 2). |
| `discovery/presentation/lawyer_directory_screen.dart` | S14, S15, S23, S24 (S09 replaced) | Partial | Bar, heading, city pill, Lawyers tab and location-off card match. No ratings, distance or category tiles (no data, approved). The filter sheet (S15) has no distance, rating, available-now or saved filters. Loading (S23) is a plain progress bar, not the S23 card. |
| `discovery/presentation/lawyer_portfolio_screen.dart` | S17 | Match | Approved Screen 16 (`7a8521e`); no cases count or distance (no data). |
| `discovery/presentation/consultation_request_screen.dart` | S18 | Partial | Bar and heading fixed. No lawyer card, matched-rights chips, phone-share switch or "What happens next"; purpose is a radio list; extra Back. |
| `discovery/presentation/report_lawyer_screen.dart` | S20 | Partial | Bar and heading fixed. No lawyer card, "To Admin" pill or "What happens next"; extra Back. |
| `discovery/presentation/request_sent_screen.dart` | S25 | Match | Approved Screen 11. |
| `profile/presentation/citizen_history_screen.dart` | S10 | Partial | Bar, heading, My Profile link and History tab match. The body is a plain list (no case card, lawyer contact or upcoming dates) with an extra Lawyers button. |
| `profile/presentation/citizen_profile_screen.dart` | S16 | Match | Approved Screen 10 and the routing fix (History tab). |
| `account/presentation/consent_screen.dart` | S02 | Match | Branded bar and Privacy & Safety heading; the approved six paragraphs instead of the shield and toggles (Screen 15). |
| `auth/presentation/authentication_screen.dart` | S01 | Partial | Top bar fixed. Google and Facebook only (no name, phone or code, as approved); the role choice sits under Create account with no Admin card; no "Why HaqSathi" list or terms line. |
| `account/presentation/account_screen.dart` | none | No match, kept | See "Design check". |
| `lawyer_application/presentation/lawyer_application_screen.dart` | none | No match, kept | See "Design check". |
| `AppStartScreen` in `app/router/app_router.dart` | none | No match, kept | See "Design check". |
| `lawyer_profile/presentation/lawyer_work_screen.dart` | S03, S04, S21 | Match | Approved Screens 6 and 12; availability, voice notes and fees not connected. |
| `lawyer_profile/presentation/lawyer_profile_screen.dart` | S06 | Match | Approved Screen 4; it builds its own bottom bar with the same look as the shared one. |
| `earnings/presentation/earnings_screen.dart` | S05 | Match | Approved Screen 5; charts left out (no data). |
| `cases/presentation/new_case_screen.dart` | S19 | Match | Approved Screen 7. |
| `admin/presentation/admin_overview_screen.dart` | S11 | Match | Approved Screen 8; figures not connected. |
| `admin/presentation/admin_review_screen.dart` | S12 | Partial | Bar and heading fixed. Title "Lawyer verification" (design: "Verify Advocate"); no Pending pill, education, document link, checklist or recent decisions; extra Back and Sign out. |
| `admin/presentation/admin_reports_screen.dart` | S13 | Match | Approved Screen 9. |

- **Phone screenshots** (English, light, the owner's test citizen account): `build/design_audit/device_check/full_check/01_find_a_lawyer.png`, `02_ask_rights.png`, `03_emergency_guide.png`, `04_history.png`, `05_profile_settings.png`. Each shows the branded bar, the right selected tab and icons above labels; no cut-off text. Only navigation taps were used (Rights, Emergency, History tabs and the My Profile link). Account: no screenshot. No screen links to it and a signed-in citizen is never sent there (`50be00b`), so navigation taps cannot reach it.
- **Widget renders:** `build/design_audit/widget_check/full_check/` (Send Request, Report Lawyer, License Review and Sign in; English and Urdu, light and dark; synthetic fakes). No cut-off text, Urdu included.
- **Not verified on the phone:** lawyer and admin screens (citizen account); Send Request and Report Lawyer (the directory returns no lawyers for this account); Urdu and dark mode.
- **Content note:** Ask Rights' loading state reuses S23's sentence "You can still read your rights while you wait", which reads oddly while the rights themselves are loading.

### 2026-12-22 Design check

- **Method:** every full-screen widget (the 20 `*_screen.dart` files under `lib/features`, plus `AppStartScreen` in `lib/app/router/app_router.dart`; `lib/app/widgets/entry_page.dart` is a shared page shell, not a screen) was matched to frames S01 to S25 and compared for colours (the HTML's haq-* tokens), text, top bar and heading row, and bottom navigation with its selected tab. The table is in "Full check" above.
- **Moves to `quarantine/unmatched/`:** none. Three screens match no frame, but each is the only screen for a flow the app needs, so moving them would break sign-up and account handling rather than only the look. They are kept in place until the owner decides:
  - `lib/features/account/presentation/account_screen.dart` (the Account page): the only screen for a failed account check, inactive or suspended accounts, and the sign-up choice confirmation. Only its Citizen and Lawyer choice relates to S01's role cards. Without it, a new sign-up and these accounts would have no screen.
  - `lib/features/lawyer_application/presentation/lawyer_application_screen.dart`: the citizen's lawyer application (licence number, bar council, pending or rejected status). It is the applicant side of the fields S12 reviews and the only way to submit a licence.
  - `AppStartScreen` in `lib/app/router/app_router.dart`: the launch and loading screen at `/`. It is not a separate file, and the router needs it.
- **Fixed (presentation only, no behaviour change):** Send Request (S18) and Report Lawyer (S20): branded top bar and heading row with the existing titles. License Review (S12): branded top bar and heading row. Sign in (S01): branded top bar. Theme: primary colour and page backgrounds.
- **Already correct:** all three bottom bars (citizen, lawyer, and the lawyer profile's own bar) are Material `NavigationBar`s with icons above labels. HaqPalette matches the HTML tokens in light and dark.
- **Frames without a screen of their own:** S09 (GPS "Nearby Lawyers", replaced by S14 and S24 since location is not used), S15 (the directory's filter sheet), S21 to S25 (states inside the lawyer requests, Ask Rights, directory and request screens).

### 2026-12-22 Round 2: partial screens

- **Scope:** owner's round 2 list: the demo path on the phone, then the partial screens S18, S20, S12, S01, S10, S15 and S23 in that order, and two owner decisions (Ask Rights loading text, the old synthetic project folder). Only the owner's test citizen account was used. No form was submitted, no request or report was sent, nobody signed out, and no hosted write was made. The phone's only backend reads were the screens' own loads.
- **Demo path (before the changes):** debug APK built with the local config file and installed; the phone was already signed in. Screenshots: `build/design_audit/device_check/demo_path/00_launch.png`, `01_find_a_lawyer.png`, `02_ask_rights.png`, `03_emergency_guide.png`, `04_history.png`, `05_my_profile.png`.
- **Send Request (S18):** lawyer card (initials, name, specialty, "Accepts free cases") at the top. It reads the portfolio that the screen underneath has already loaded, so the normal flow makes no new backend call; while it loads only the passed name shows, and the card is left out if the portfolio cannot be read. "What happens next" card after the button: (1) the lawyer receives the request, (2) if they accept, History shows it as accepted, (3) calling the lawyer, sharing documents and sending more details: Not connected yet. The phone-share switch is left out; its sentence is shown with "Not connected yet", because the withdrawal rule is undecided.
- **Report Lawyer (S20):** the same lawyer card, with specialty and city as in the frame. "What happens next": (1) the admin reviews the report, (2) the admin can dismiss it or suspend the lawyer (both exist in Reports & Content), (3) flagging serious or repeated reports: Not connected yet (no such backend rule).
- **License Review (S12):** title and heading "Verify Advocate" (the Urdu stays "وکیل کی تصدیق"); the Account page link keeps "Lawyer verification". Review checklist: a heading with "Not connected yet" and nothing ticked. Its checks need the bar council listing, courts and education, which the application does not collect (it has licence number, bar council, name, city and submission date only), so no fake ticks are shown.
- **Sign in (S01):** static "Why HaqSathi" list, worded to what the app does: rights articles in Urdu and English; an emergency guide for police stops and arrests with an SMS alert to the emergency contact; verified lawyers by city, including lawyers who accept free cases. Left out from the frame: "near you" (location is not used), "in one tap" (the alert opens the SMS app; the person still sends it) and the note that the phone number is shared after acceptance (phone sharing is not connected).
- **History (S10):** cards in the frame's order. Case tracker: title, stage and progress chip, court, progress bar, latest update (earlier updates are still listed under it). Request cards: purpose, date, status chip (Sent, Accepted, Declined, Cancelled) and description. Saved question: date and matched article chips. Upcoming dates: the next hearing of each shared case, if it is still ahead. A mint note that the app does not store documents, and "Need more help?" links to the Rights and Lawyers tabs (they replace the old Lawyers button). Not connected yet: the lawyer's name on cases and requests; call, WhatsApp and PDF or FIR sharing on accepted requests. Data: the same three tables and the same calls; the queries now also read the question's date and matched article numbers and the request's purpose and date, columns the citizen could already read (table-level select grant, rows limited by RLS). Hearing dates already past are no longer shown. Text people wrote is shown inside a Unicode isolate, so English keeps its word and punctuation order in an Urdu card, and the reverse.
- **Filter sheet (S15):** no change. Each missing filter lacks an existing field: distance (location is not used), minimum rating (no ratings exist), available now (the directory already lists only available lawyers), the live match count (it needs a new count query) and saved filters (no storage).
- **Loading (S23):** the plain progress bar is replaced by the frame's five placeholder lawyer cards and the mint note "This usually takes a few seconds. You can still read your rights while you wait." The label stays "Looking for lawyers…" (the frame's "near you" is not true here). The placeholders pulse, and hold still when the phone asks for reduced motion.
- **Ask Rights loading (owner decision):** "Loading articles…" and "This usually takes a few seconds." S23's "You can still read your rights while you wait" is no longer shown there, since the rights are what is loading.
- **Old synthetic project (owner decision):** `build/admin_synthetic_project` (the fake-backend admin review app from 2026-12-20, 1,688 files, 2.2 GB) is now `build_old/admin_synthetic_project`, nothing deleted. `/build_old/` was added to `.gitignore` and `build_old/**` to the analyzer excludes, so it stays out of git status and `flutter analyze`. A single folder rename was refused because a process held handles inside the folder (stopping the Gradle daemon did not release it), so the move was finished item by item with renames and then `robocopy /MOVE` (925 files, 0 failed). While the folder was half moved, a background tool, most likely the IDE's automatic `pub get`, wrote two small Flutter cache files (24 and 2 bytes) into the new folder; they were renamed `*.regenerated_2026-12-22`, and the original cache files were moved in beside them. `dart format .` over the whole repository still stops on a long path in another old folder, `build/d2_synthetic_project`; formatting the tracked Dart files works.
- **Unreviewed Urdu (my translations):** the S18 and S20 steps and the phone-share sentence; "جائزے کی فہرست" (S12); the S01 list and "حق ساتھی کیوں"; the History labels ("بھیجی گئی", "محفوظ سوال", "آنے والی تاریخیں", "تازہ ترین اپڈیٹ", "پچھلی اپڈیٹس", "مزید مدد چاہیے؟", the documents note, the two help links and the call and WhatsApp line); "آرٹیکل لوڈ ہو رہے ہیں…" (Ask Rights). The S23 note reuses Ask Rights' existing Urdu sentence.
- **Verification:** `dart format` over the 147 tracked and new Dart files: 0 changed. `flutter analyze`: No issues found. `flutter test`: 306 passed, 1 skipped (the development pin check), 0 failed, including 12 new tests: the lawyer card and steps (English and Urdu, loading, unreadable portfolio), the History cards (data, missing data, links, narrow Urdu at 1.5x text), the sign-in list, the S12 title and checklist, and the reduced-motion placeholders. Re-run after the phone fix below: the same counts (its gap check was added to an existing History test).
- **Widget renders:** `build/design_audit/widget_check/round_2/` (28 PNGs: S18, S20, S12, S01, S10, S23 and Ask Rights loading; English and Urdu, light and dark; synthetic fakes; full page height). Each render fails on any layout error; none occurred.
- **Phone (round 2):** debug APK rebuilt with the fix below and installed; the phone was signed in with the test citizen account; navigation taps only. History's new query runs on the hosted database without an error (an unknown column or a missing grant would show "Unable to load history."). This account has no history, so the phone shows the empty state ("Nothing here yet.", the documents note, "Need more help?"); the page fits one screen, so the swipe shows the same view. The case, request and question cards are checked by the widget renders only. Found on the phone and fixed before committing: the loading bar and the "Nothing here yet." card touched the documents note; they now keep the 10px gap the other cards have, and the empty-history test checks it. Find a lawyer: the S23 loading state was caught just after the tab tap ("Looking for lawyers…" and the first placeholder card; the rest is below the fold). Ask Rights: its loading text was not caught (the articles were already loaded). Not reachable on the phone: Send Request and Report Lawyer (the directory lists no lawyers for this account, which has no city set), Verify Advocate (admin only), Sign in (needs signing out). Screenshots in `build/design_audit/device_check/round_2/`: before the fix `01_history_tap_b.png` (loading) and `02_history_top.png`; after it `09_history_fixed_tap_b.png` (loading), `10_history_top.png` and `11_history_lower.png`; `05_find_a_lawyer_tap_b.png` (S23 loading), `06_find_a_lawyer_loaded.png`, `08_ask_rights_loaded.png`. The `*_a.png` captures were taken before the screen changed.
- **Commits:** `253170e` Send Request (S18), `1ee1c5d` Report Lawyer (S20), `4e68971` License Review (S12), `5390a21` Sign in (S01), `3db6a16` History (S10), `784d2bd` Loading (S23), `63e51ea` Ask Rights loading text, `63d2130` build_old ignore and analyzer exclude; this entry is the ninth. Each area was staged on its own, with `git diff --cached --stat` shown first. Not pushed.

### 2026-12-22 Lawyer application status screen and Profile link

- **Scope:** owner's request: a status screen for pending and rejected applicants, a "Lawyer application" link on Profile & Settings, and the Account page kept for inactive and suspended accounts. Only the owner's test citizen account was used. No hosted write was made: the account's application was already pending when the phone check began (the server records it as submitted on 22 Dec 2026), and no command of mine submitted it. The server refuses a second submission while one is pending, so the one write the owner allowed (submitting this account's own application) was not needed.
- **Where applicants were sent before:** pending and rejected applicants keep the Citizen role, so they landed on Find a lawyer like any citizen. Their status was shown only on the lawyer application form (`/citizen/lawyer-application`), which was linked only from the Account page (never shown to a ready account) and from the Lawyer sign-up choice. Lawyer accounts that are not verified (in practice, suspended) go to the Account page. The server makes an applicant a Lawyer only on approval, so a pending or rejected Lawyer account does not occur.
- **Status screen (`/citizen/lawyer-application/status`):** no design frame shows an account or application status screen ("Pending" appears only on the admin side, S11 and S12), so it uses the existing branded top bar and heading row with the title "Lawyer application", and the History tab selected, as on Profile & Settings. One card: Status (a pill: "Not applied yet" in mint, "Pending review" in S12's pending colours, which have no dark version, "Rejected" in the theme's error colours), Submitted (the local date, for example "22 Dec 2026"), the status message and, when rejected, "Reason" with the administrator's reason in its own text direction. No application: "Start your application"; rejected: "Correct your details"; both open the existing form, which already handles correction and resubmission. Pending: no button. Below the card: "Current account: Citizen". Loading, failure and Try again reuse the form's texts.
- **Data:** no new backend call. `get_my_lawyer_application` already returned `submitted_at` and `rejection_reason`; the date is now read into `LawyerApplication.submittedAt` (an unreadable value is a format error, like the other fields).
- **Form:** its pending state now shows the same status card, so the date shows right after submitting.
- **Profile link:** a "Lawyer application" card after Settings, with the status under the title. Shown only to a ready account that passes the citizen gate with no application, or a pending or rejected one; hidden for verified and suspended lawyers, admins and inactive accounts. It opens the status screen; Back returns to Profile & Settings.
- **Route gate:** the status screen admits the same citizens as the form. Others are redirected as before: a verified lawyer to Requests, inactive and suspended accounts to the Account page, a signed-out user to sign in.
- **Account page:** unchanged; still for inactive and suspended accounts, a failed account check and the sign-up choice. Landing is unchanged: applicants still land on Find a lawyer.
- **Found on the phone and fixed:** the link's tap and text were merged into one accessibility node with the page around it (Save Profile down to Sign out), together with the storage note below the link. The phone check finds labels through that tree, so its tap on "Lawyer application" landed in the middle of the merged node: on the Dark mode switch, which turned the app's dark mode off. That setting is stored on the phone only (`ui.theme`), so nothing changed on the server; it was switched back on straight away (the phone's own theme is light, so the app's stored choice had been dark, and it is dark again). The link is now one button with only its own text (title and status); the three link tests check this and failed before the fix.
- **Tests (15 new):** `lawyer_application_status_screen_test.dart` (5: no application, pending, rejected, a failed read then Try again, and the whole app in narrow Urdu, dark, at 1.5x text); `lawyer_application_link_test.dart` (8: the link for no application, pending and rejected, each with its screen-reader button; hidden for a verified lawyer, a suspended lawyer, an admin and an inactive citizen; History, My Profile, the link, the status, Back); the route gate in `route_access_test.dart`; the date in the repository test.
- **Verification:** `dart format` on the 12 changed and new Dart files: 0 changed. `flutter analyze`: No issues found. `flutter test`: 321 passed, 1 skipped (the development pin check), 0 failed; run before and after the phone fix.
- **Widget renders:** `build/design_audit/widget_check/status_screen/` (12 PNGs: the status screen and the Profile link for no application, pending and rejected; English light and Urdu dark; synthetic data). None had a layout error.
- **Phone:** debug APK built with the local config file and installed, and again after the fix; the phone was signed in with the test citizen account; navigation taps only, apart from the mistaken Dark mode tap and the tap that undid it. Path: History, My Profile, swipe, the link ("Pending review"), the status screen (Pending review, Submitted 22 Dec 2026, the pending message, Current account: Citizen, no button, no reason), Back to Profile & Settings. Screenshots in `build/design_audit/device_check/status_screen/`: after the fix `06_profile_link_pending.png`, `07_status_open_b.png`, `08_status_pending.png` and `09_back_on_profile.png`; before it `01_profile_link_half_hidden.png` and `02_profile_link_pending_before_fix.png`; the mistaken tap `03_mis_tap_dark_mode_a.png` and `03_mis_tap_dark_mode_b.png`; `05_dark_mode_restored.png`. `07_status_open_a.png` was taken before the screen changed.
- **Not verified on the phone:** the no-application and rejected states (this account is pending; a rejection needs an administrator's decision, a hosted write not allowed here), Urdu, and TalkBack itself (the button node was checked in the accessibility dump only).
- **Warning:** if the test account's application is approved in Admin, the account becomes a Lawyer and loses the citizen screens. Rejecting it, or leaving it pending, keeps it as the citizen demo account.
- **Unreviewed Urdu (my translations):** new: "جمع کرانے کی تاریخ" (Submitted), "ابھی درخواست نہیں دی" (Not applied yet), "درخواست شروع کریں" (Start your application), "اپنی معلومات درست کریں" (Correct your details). Words already in the app's Urdu, reused: "حیثیت" (Status), "جائزہ زیر التوا" (Pending review), "مسترد" (Rejected).
- **Not changed (follow-ups):** applicants still land on Find a lawyer at launch; the review date (`reviewed_at`) is received but not shown.
- **Commits:** `b899b1a` submission date, `5e1e756` status screen and route, `eae0711` Profile link; this entry is the fourth. Each area was staged on its own, with `git diff --cached --stat` shown first. Not pushed.

### 2026-12-22 Status screen as the applicant's home, and the review date

- **Scope:** owner's request: a citizen whose lawyer application is pending or rejected lands on the application status screen, and the status screen shows the review date when the server sends one. Only the owner's test citizen account was used. No application was approved, rejected or changed, and no hosted write was made; the phone's backend calls were the screens' own reads.
- **Landing:** pending or rejected: the status screen (`/citizen/lawyer-application/status`) is the home screen, with no Back arrow; the bottom bar reaches the other tabs. These applicants keep the Citizen role and every citizen screen. No application: Find a lawyer, as before. Verified lawyers (Requests) and admins (Admin Overview) are unchanged, and inactive and suspended accounts keep the Account page. The application form's Back, which opens the home screen, now opens the status for these applicants. This replaces the "Not changed" note in the entry above.
- **Review date:** `get_my_lawyer_application` already returned `reviewed_at`; it is now read into `LawyerApplication.reviewedAt`, with no new backend call (an unreadable value is a format error). The status card shows "Reviewed" with the local date after "Submitted" when the server sends one; with none, the row is left out. The database keeps no review date on a pending application, always has one on a rejected one, and clears it on resubmission, so in practice the row shows on rejected applications.
- **Tests (6 new):** new `test/features/lawyer_application/status_landing_test.dart` (the whole app from a saved session: pending and rejected land on the status, no application lands on Find a lawyer, a verified lawyer still lands on Requests; the pending test also opens Find a lawyer from the Lawyers tab); a review date test in `lawyer_application_status_screen_test.dart`, with "no review row" checks for pending and for a rejected response without a date; the review time in the repository test. Changed: the landing rules in `landing_redirect_test.dart` and `route_access_test.dart`, which expected the old Find a lawyer landing, and the narrow Urdu dark test, which now checks the rejected landing (and the Urdu review label) instead of opening the page itself. Against the old landing rule, the new pending and rejected landing tests fail (they land on `/citizen/lawyers`).
- **Verification:** `dart format` on the 9 changed and new Dart files: 0 changed. `flutter analyze`: No issues found. `flutter test`: 327 passed, 1 skipped (the development pin check), 0 failed. The first two commits were also checked without the screen change: analyze clean, and the lawyer application, router and profile tests passed.
- **Phone:** debug APK built with the local config file and installed; the phone was awake, unlocked and signed in with the test citizen account. A cold start from the saved session opened the status screen as home: Pending review, Submitted 22 Dec 2026, no review row (pending), no Back arrow, Current account: Citizen (`build/design_audit/device_check/status_landing/01_launch_status_landing.png`). One navigation tap on the Lawyers tab opened Find a lawyer (`02_lawyers_tab_still_open.png`).
- **Not verified on the phone:** the rejected landing and the review row (a rejection needs an administrator's decision, which was not allowed here), and Urdu.
- **Unreviewed Urdu (my translation):** "جائزے کی تاریخ" (Reviewed).
- **Commits:** `67a66f3` review date data, `3297767` landing, `08f75a1` review date on the status screen; this entry is the fourth. Each area was staged on its own, with `git diff --cached --stat` shown first. Not pushed.

### 2026-12-22 Small text fixes: licence count plural and Cases tab spacing

- **Scope:** owner's request: two small text fixes, with no behaviour change and no other screen changed. Committed later as `9aaceae` (licence count) and `a488de0` (Cases tab spacing); not pushed.
- **Licence count (admin Licenses tab):** "1 applications pending" now reads "1 application pending"; other counts read "N applications pending". The text comes from a new plural string, `adminApplicationsPending`, in `lib/l10n/app_en.arb` and `app_ur.arb`, in the same `=1`/`other` form as the existing year strings. `flutter gen-l10n` regenerated `lib/l10n/generated/`, which gained only this string. The Urdu plural ("درخواستیں زیرِ جائزہ") is the screen's earlier text, moved unchanged. The loading text is unchanged.
- **Cases tab spacing:** each block on the Cases tab ("No cases yet." or each case card, Upcoming hearings with its "Not connected yet" note, and the shared-case note) is now followed by a 12 px gap. That is the gap this screen leaves below the Requests empty-state card and the app's usual gap between cards, so the last gap sits above "+ New Case". Case cards touched each other before and are now 12 px apart. The Requests tab is unchanged: its request cards, and its "Verified Advocate" and "No requests yet" cards, still touch.
- **Tests (2 new, 1 changed):** new `test/features/lawyer_profile/lawyer_cases_tab_test.dart`: with two case cards, the gaps between the cards, from the second card to Upcoming hearings, from its note to the shared-case note, and from there to "+ New Case" are each 12 px. A new plural test in `admin_overview_screen_test.dart` covers 1 and 2, in English and Urdu. The Licenses link test there expected the old "1 applications pending" and now expects "1 application pending". Before the fix, the spacing test measured 0 px between the cards and both licence tests failed.
- **Verification:** `dart format` on the 7 changed and new Dart files: 2 changed (new lines), then 0. `flutter analyze`: No issues found. `flutter test -j 8`: 329 passed, 1 skipped (the development pin check), 0 failed.
- **Phone:** debug APK built with the local config file and installed with `adb install -r`. Google's account chooser was used by position only, as in the role check. Gestures were taps, apart from two scroll swipes on Profile & Settings to reach the owner's Sign out and two in the chooser to reach the admin entry. Admin test account, Licenses tab: "1 application pending" (`build/design_audit/device_check/small_fixes/admin_licenses.png`). Lawyer test account, Cases tab with no cases: "No cases yet.", Upcoming hearings with its note, the shared-case note and "+ New Case", each 12 dp apart (`small_fixes/lawyer_cases.png`). Nothing was approved, rejected, accepted, declined, marked paid or submitted. The owner account was signed back in afterwards and opened on its status screen.
- **Not verified on the phone:** two or more pending applications (the plural), case cards (this lawyer has no cases) and Urdu; these are covered by widget tests only.
- **Unreviewed Urdu (my translation):** "1 درخواست زیرِ جائزہ" (1 application pending), the singular of the existing "درخواستیں زیرِ جائزہ".

### 2026-12-22 Requests tab spacing, offline and retry tests

- **Scope:** owner's request: the Requests tab spacing, offline and error checks with widget tests only, and a check of the Urdu list. No other screen was changed. Not installed on the phone in this slice. Committed later as `f021479` (Requests spacing and its tests) and `0149d0b` (the offline and retry tests); not pushed.
- **Requests tab spacing (`lawyer_work_screen.dart`):** request cards are now 12 px apart, the same gap as on the Cases tab, and the "Verified Advocate" card has a 12 px gap below it, so it no longer touches "No requests yet". The gap is part of the card, so there is no extra space when the card is hidden; when there are requests, it also sits between the card and the filter buttons. Unchanged: the filter buttons still touch the first request card, the last card still touches the counts line, and the lines below it have no gaps. The Cases tab is unchanged.
- **Tests (5 new):**
  - `test/features/lawyer_profile/lawyer_requests_tab_test.dart` (new file, 2 tests): "Verified Advocate" to "No requests yet" is 12 px; two request cards are 12 px apart, and so are the card and the filter buttons. Before the change both tests failed, measuring 0.0 px; after it, both pass.
  - Offline Ask Rights with the bundled draft articles, not a fake (`ask_rights_offline_state_test.dart`): the offline banner and the articles show, and searching "magistrate" keeps article 10 and hides article 9.
  - Offline Emergency guide, with the saved-contact load failing as it does with no network (`emergency_guide_screen_test.dart`): the steps, "Keep a record", both helplines and the danger note still show; the contact error shows and the SMS button is hidden.
  - History error and retry (`citizen_history_screen_test.dart`): a failing load shows "Unable to load history."; "Retry" loads once more and shows the case.
  - Already covered, so no test was added: Find a lawyer ("failure and retry show an empty state without private error details" in `lawyer_directory_widget_test.dart`) and Ask Rights ("error offers retry that reloads the content" in `ask_rights_screen_test.dart`). The offline banner copy, the hidden Find a lawyer entry and the Urdu offline copy were already tested in `ask_rights_offline_state_test.dart`.
- **Found, not changed:** the Emergency guide's contact error ("Your emergency contact could not be loaded. Try again.") has no Try again button, and the guide does not read the connection state. History's retry button says "Retry", not "Try again".
- **Verification:** `dart format` on the 5 changed and new Dart files: 1 changed. `flutter analyze`: No issues found. `flutter test -j 8`: 334 passed, 1 skipped (the development pin check), 0 failed. Debug APK built with `flutter build apk --debug --dart-define-from-file=supabase.local.json`; its SHA-256 is `fbcd353735ff9934132aa4ba4ca3047f54d9a99e625495a3c6b756e0b38e13c9`, saved in `build/logs/requests_spacing.txt`. The APK was not installed.
- **Not verified on the phone:** the Requests spacing and the offline behaviour. The phone's network was left on, because the wireless debugging connection depends on it.
- **Unreviewed Urdu:** no new Urdu text.

### 2026-12-22 Phone-test fixes: Urdu account header, session refresh, New Case Back

- **Scope:** owner's request: fix the three failures of the phone test (C11, C14, L7) one at a time, test each, and re-test them on the phone. Committed later as `06e8a07` (C11 and C14) and `ce4cab4` (L7); not pushed. Full report: `build/logs/phone_fix_2026-12-22.md`.
- **C11, Urdu account header (Profile & Settings):**
  - **Cause:** the two lines under the title ("شہری" over "گوگل کے ذریعے سائن ان") used the theme's fixed line heights, 24 and 16 px. NotoNastaliqUrdu needs 2.5 times its font size, so in Urdu the lines collided.
  - **Fix:** in Urdu both lines use a line height of 2.5 (`AppTheme.urduLineHeight`); English keeps the theme's heights. Only the screen's own account block (`_Identity`) changed.
  - **Shared header:** the branded header strip the other screens share (`EntryScreenHeader`) sets no line height and was not changed. In Urdu on the phone, Find a lawyer, Ask Rights, Emergency Guide and Admin Overview show no overlap.
- **C14, theme switch jumping to home:**
  - **Cause:** the theme was not the cause; the router is built once and the theme does not rebuild it. Any Supabase auth event, including the hourly token refresh, set the sign-in state back to "starting". The account was then loaded again, the router sent the open screen to the start screen while it loaded, and then to home. On the phone, a refresh happened to land on a theme switch.
  - **Fix (`authentication_controller.dart`):** a refresh for the user already signed in keeps the signed-in state while it is handled, and the account is rechecked in place. A new sign-in, another user, sign-out and expiry still start afresh.
- **L7, New Case Back:**
  - **Cause:** "+ New Case" used `context.go`, so New Case was the only page and Back closed the app.
  - **Fix:**
    - "+ New Case" now uses `context.push`, so Back returns to Cases.
    - On New Case, Back and Cancel leave an empty form at once. With any entry (text, case type, date, time, reminder or Free), they ask "Discard this case?" with "Keep editing" and "Discard", and only Discard leaves.
    - A saved case returns to Cases, which reloads its list.
    - With nothing under New Case, leaving opens Cases instead of closing the app.
  - **Changed with it:** Cancel used to leave at once; it now asks too.
- **Tests (11 new):**
  - `session_refresh_test.dart` (new file, 3): a refresh for the signed-in user never passes through "starting"; another user and a new sign-in still do.
  - `citizen_profile_screen_test.dart` (3):
    - The Urdu lines are at least the font's height (read from the bundled font) and do not overlap, and English keeps its heights.
    - Switching Dark mode keeps Profile & Settings open, checked frame by frame.
    - A session refresh, with a 300 ms account read, keeps Profile & Settings open and rechecks the account once.
  - `new_case_screen_test.dart` (5, the whole app as a verified lawyer, New Case opened from Cases):
    - Empty-form Back returns to the same Cases screen without closing the app.
    - With an entry, Back asks, and Keep editing keeps the text.
    - With an entry, Discard returns to Cases.
    - Cancel asks too.
    - A saved case returns to Cases and reloads the list.
  - `profile_fakes.dart`: the fake session counts account reads and can delay them.
  - **Without the fixes, 8 of the 11 fail:**
    - The Urdu test measured 24.0 px (it needs at least 40).
    - The same-user refresh tests saw "starting" and the start screen (`/`).
    - With the old `context.go`, all 5 New Case tests failed.
  - **The other 3 pass either way:** they check that the fix does not go too far. Another user and a new sign-in still start afresh, and the theme switch was never the cause.
- **Verification:**
  - `dart format` on the 9 changed and new Dart files: 2 changed, then 0.
  - `flutter analyze`: No issues found.
  - `flutter test -j 8`: 345 passed, 1 skipped (the development config check), 0 failed.
  - Debug APK built with `flutter build apk --debug --dart-define-from-file=supabase.local.json`: SHA-256 `f56123c29e828d60a7dfe35577e7ce554ff5c2a7fbb807b27b16eca0935bddbf`. Installed with `adb install -r`; the installed copy has the same hash.
- **Phone (23:09–23:27):** the three test accounts were picked in Google's chooser by position only. Screenshots are in `build/logs/phone_shots/` (`f1_*`, `f2_*`, `f3_*`).
  - **Owner account, C11:** in Urdu, the account lines no longer overlap; English is unchanged.
  - **Owner account, C14:** 6 Dark mode switches; Profile & Settings stayed each time.
  - **Admin test account:** Admin Overview's header in Urdu.
  - **Lawyer test account, L7:**
    - Empty-form Back returned to Cases.
    - With text typed, Back asked; Keep editing kept the text; Discard returned to Cases.
    - Cancel with a case type chosen asked too.
    - Nothing was saved, approved, rejected or submitted.
  - **Logs:** no crash, and no Flutter error.
  - **At the end:** the owner account is signed in on its "Pending review" status screen, still a Citizen, in English with dark mode on.
- **Not verified on the phone:** a token refresh, which cannot be triggered on demand (covered by the tests), and saving a case (not connected).
- **Found, not changed:** the bottom tabs on New Case leave without asking, even with entries.
- **Unreviewed Urdu (my translations):** "یہ مقدمہ ترک کریں؟" (Discard this case?), "ترمیم جاری رکھیں" (Keep editing), "ترک کریں" (Discard).

### 2026-12-22 Unreviewed Urdu: strings not listed before

- **What was checked:** every Urdu string in the app code (inline text in `lib/` and `lib/l10n/app_ur.arb`, without the generated files) that is new since commit `f97f573`, the last commit before the screen-by-screen rebuild. No review of the app's Urdu is recorded. The per-slice "Unreviewed Urdu" notes start with that rebuild, so it is the baseline. The 264 Urdu strings already in the app at `f97f573` come under the release gate for reviewed Urdu and are not listed one by one.
- **Result:** 251 Urdu strings are new since then. 63 were already quoted in the slice notes in this file. The other 188 were not quoted, or only inside a longer phrase; some notes name them only as a group, for example "the S18 and S20 steps". They are listed below and are all unreviewed. Nothing was translated or changed: each string is copied from the code, with the English beside it. Placeholders are shown as `{name}`. A string that differs from an older one only by its end punctuation is not counted as new.
- **Not in this list:** the Urdu summaries in `assets/content/articles_draft_UNREVIEWED.json` (see "Legal review of the rights text" under Remaining work) and the city names in `android/app/src/main/assets/geonames_pk_reviewed_aliases.json`.
- **The 188 strings, by screen:**

- **Ask Rights (Screen 1)** (`lib/features/rights/presentation/ask_rights_screen.dart`), 16:
  - "حقوق لوڈ نہیں ہو سکے" ("Rights could not be loaded")
  - "ابھی کوئی آرٹیکل نہیں" ("No articles yet")
  - "حقوق کا مواد ابھی دستیاب نہیں۔" ("Rights content is not available yet.")
  - "کوئی آرٹیکل نہیں ملا" ("No article matches")
  - "مختصر لفظ لکھیں، جیسے "گرفتاری" یا "police"۔" ("Try a shorter word, such as "arrest" or "police".")
  - "تلاش صاف کریں" ("Clear search")
  - "حقوق پوچھیں" ("Ask Rights")
  - "بتائیں کیا ہوا، یا آرٹیکل تلاش کریں۔" ("Describe what happened, or search an article.")
  - "ایمرجنسی: پولیس نے کسی کو روکا یا گرفتار کیا" ("Emergency: police stopped or arrested someone")
  - "ایمرجنسی گائیڈ کھولیں →" ("Open the emergency guide →")
  - "صورتحال یا آرٹیکل تلاش کریں" ("Search situation or article")
  - "آرٹیکل نمبر کے مطابق دیکھیں" ("Browse by article")
  - "خلاصے قانونی جائزے سے پہلے کے مسودے ہیں۔ انہیں قانونی مشورہ نہ سمجھیں۔" ("These summaries are drafts, not legal advice.")
  - "عموماً چند سیکنڈ لگتے ہیں۔" ("This usually takes a few seconds.")
  - "اہم الفاظ" ("Keywords")
  - "بند کریں" ("Close")
- **Emergency Guide (Screen 2)** (`lib/features/emergency/presentation/emergency_guide_screen.dart`), 13:
  - "ایس ایم ایس ایپ نہیں کھل سکی۔" ("The SMS app could not be opened.")
  - "ایمرجنسی گائیڈ" ("Emergency Guide")
  - "خاندان کو الرٹ" ("Family alert")
  - "ایمرجنسی رابطہ لوڈ نہیں ہو سکا۔ دوبارہ کوشش کریں۔" ("Your emergency contact could not be loaded. Try again.")
  - "پہلے پروفائل میں ایمرجنسی رابطہ شامل کریں۔" ("Add an emergency contact in your profile first.")
  - "ایمرجنسی رابطہ" ("Emergency contact")
  - "SMS کھولیں" ("Open Pre-Filled SMS")
  - "لوکیشن لنک شامل نہیں۔" ("Location link not included.")
  - "قانونی امداد کی ہیلپ لائنز" ("Legal aid helplines")
  - "یہ نمبر ابھی سرکاری طور پر تصدیق شدہ نہیں ہیں۔" ("These numbers are not yet verified against official sources.")
  - "وزارت انسانی حقوق: 1099" ("Ministry of Human Rights: 1099")
  - "پولیس مددگار: 15" ("Police Madadgar: 15")
  - "اگر خطرہ ہو تو پہلے مدد بلائیں۔" ("If you are in danger, call for help first.")
- **Find a lawyer (Screen 3)** (`lib/features/discovery/presentation/lawyer_directory_screen.dart`), 1:
  - "عموماً چند سیکنڈ لگتے ہیں۔ انتظار کے دوران آپ اپنے حقوق پڑھ سکتے ہیں۔" ("This usually takes a few seconds. You can still read your rights while you wait.")
- **Earnings (Screen 5)** (`lib/features/earnings/presentation/earnings_screen.dart`), 22:
  - "ادائیگی درج کریں؟" ("Mark this fee as paid?")
  - "{_pkr(entry.amount)} وصول ہونے کے طور پر درج ہوگا۔" ("{_pkr(entry.amount)} will be recorded as received.")
  - "ادائیگی درج کریں" ("Mark Paid")
  - "ادائیگی درج نہیں ہو سکی۔ دوبارہ کوشش کریں۔" ("Payment could not be recorded. Try again.")
  - "آمدنی لوڈ ہو رہی ہے…" ("Loading earnings…")
  - "آمدنی ابھی منسلک نہیں" ("Earnings are not connected yet")
  - "فیس درج کرنے کی سروس منسلک ہونے کے بعد یہاں رقم دکھائی دے گی۔" ("Money you record for cases will appear here once the earnings service is connected.")
  - "آمدنی لوڈ نہیں ہو سکی" ("Earnings could not be loaded")
  - "ابھی کوئی فیس نہیں" ("No fees yet")
  - "مقدمات میں فیس درج کریں تو رقم یہاں دکھائی دے گی۔" ("Fees you add to cases appear here.")
  - "موصول رقم" ("Money received")
  - "باقی رقم" ("Still to receive")
  - "مکمل مقدمات" ("Completed cases")
  - "مفت (پرو بونو)" ("Free (Pro Bono)")
  - "باقی ادائیگیاں" ("Pending")
  - "کوئی باقی ادائیگی نہیں۔" ("No pending payments.")
  - "ادا شدہ" ("Paid")
  - "ابھی کوئی ادائیگی درج نہیں۔" ("No payments recorded yet.")
  - "مفت مقدمات" ("Free cases")
  - "کل وقت" ("All time")
  - "اس مہینے" ("This month")
  - "HaqSathi ادائیگیاں وصول نہیں کرتا۔ یہ صرف آپ کی درج شدہ فیس دکھاتا ہے۔" ("HaqSathi does not process payments. It shows only the fees you enter.")
- **Lawyer Requests and Cases (Screen 6)** (`lib/features/lawyer_profile/presentation/lawyer_work_screen.dart`), 20:
  - "دائر" ("Filed"; also in `lib/features/profile/presentation/citizen_history_screen.dart`)
  - "شہادت" ("Evidence"; also in `lib/features/profile/presentation/citizen_history_screen.dart`)
  - "دلائل" ("Arguments"; also in `lib/features/profile/presentation/citizen_history_screen.dart`)
  - "فیصلہ" ("Judgment"; also in `lib/features/profile/presentation/citizen_history_screen.dart`)
  - "بند" ("Closed"; also in `lib/features/profile/presentation/citizen_history_screen.dart`)
  - "+ نیا مقدمہ" ("+ New Case")
  - "قبول ({accepted})" ("Accepted ({accepted})")
  - "اس فہرست میں کوئی درخواست نہیں۔" ("No requests in this list.")
  - "{sent} نئی · {accepted} قبول · {declined} مسترد" ("{sent} New · {accepted} Accepted · {declined} Declined")
  - "درخواست کھولیں تاکہ صورتِ حال اور شہری کے ملائے گئے آرٹیکل دیکھ سکیں۔" ("Open a request to see the situation and the articles the citizen matched.")
  - "ابھی کوئی مقدمہ نہیں۔" ("No cases yet.")
  - "تصدیق شدہ وکیل" ("Verified Advocate")
  - "آرٹیکل {article}" ("Art. {article}")
  - "مرحلہ: {stage} ({position} از {_stageOrder.length})" ("Stage: {stage} ({position} of {_stageOrder.length})")
  - "مرحلے کی بنیاد پر پیش رفت: {(position * 100 / _stageOrder.length).round()}%" ("Stage-based progress: {(position * 100 / _stageOrder.length).round()}%")
  - "موکل کے ساتھ شیئر ہے۔ تبدیلیاں ابھی دستیاب نہیں۔" ("Shared with the client. Changes are not available yet.")
  - "اگلے مرحلے میں لے جائیں" ("Move to next stage")
  - "فوری مقدمہ اپڈیٹ" ("Quick case update")
  - "صوتی نوٹ" ("Voice note")
  - "فیس اور ادائیگی" ("Fee and payment")
- **New Case (Screen 7)** (`lib/features/cases/presentation/new_case_screen.dart`), 46:
  - "فوجداری" ("Criminal")
  - "خاندانی" ("Family")
  - "جائیداد" ("Property")
  - "لیبر" ("Labour")
  - "دیوانی" ("Civil")
  - "مقدمے کا عنوان لکھیں۔" ("Enter the case title.")
  - "موکل کا نام لکھیں۔" ("Enter the client name.")
  - "مقدمے کی قسم چنیں۔" ("Choose a case type.")
  - "عدالت یا مقام لکھیں۔" ("Enter the court or place.")
  - "اگلی سماعت کی تاریخ چنیں۔" ("Choose the next hearing date.")
  - "سماعت کا وقت چنیں۔" ("Choose the hearing time.")
  - "فیس لکھیں۔" ("Enter the fee.")
  - "نوٹس لکھیں۔" ("Enter notes.")
  - "عنوان {caseTitleMaxLength} حروف سے کم رکھیں۔" ("Keep the title under {caseTitleMaxLength} characters.")
  - "عدالت {caseCourtMaxLength} حروف سے کم رکھیں۔" ("Keep the court under {caseCourtMaxLength} characters.")
  - "نام {caseClientNameMaxLength} حروف سے کم رکھیں۔" ("Keep the name under {caseClientNameMaxLength} characters.")
  - "نوٹس {caseNotesMaxLength} حروف سے کم رکھیں۔" ("Keep notes under {caseNotesMaxLength} characters.")
  - "آج کے بعد کی تاریخ اور وقت چنیں۔" ("Choose a date and time that has not passed.")
  - "فیس صرف ہندسوں میں لکھیں۔" ("Enter the fee as whole rupees.")
  - "غیر ادا شدہ مقدمے کی فیس صفر سے زیادہ ہونی چاہیے۔" ("An unpaid case needs a fee above zero.")
  - "مقدمہ محفوظ کرنا ابھی منسلک نہیں ہے۔ آپ کا فارم محفوظ ہے۔" ("Saving cases is not connected yet. Your entries are kept on this screen.")
  - "مقدمہ محفوظ نہیں ہو سکا۔ دوبارہ کوشش کریں۔" ("The case could not be saved. Try again.")
  - "تاریخ چنیں" ("Choose a date")
  - "وقت چنیں" ("Choose a time")
  - "نیا مقدمہ" ("New Case")
  - "مقدمے کا عنوان" ("Case title")
  - "موکل کا نام" ("Client name")
  - "عدالت / مقام" ("Court / place")
  - "مقدمے کی قسم" ("Case type")
  - "اگلی سماعت کی تاریخ" ("Next hearing date")
  - "تاریخ منتخب کریں" ("Pick date")
  - "سماعت کا وقت" ("Hearing time")
  - "وقت منتخب کریں" ("Pick time")
  - "یاد دہانی" ("Remind me" / "Reminder"; also in `lib/features/lawyer_profile/presentation/lawyer_work_screen.dart`)
  - "کوئی نہیں" ("None")
  - "ایک دن پہلے" ("1 day before")
  - "ادائیگی" ("Payment")
  - "غیر ادا شدہ" ("Unpaid")
  - "فیس (روپے)" ("Fee (Rs.)")
  - "نجی نوٹس (صرف آپ دیکھ سکتے ہیں)" ("Private notes (only you can see)")
  - "موکل کو اطلاع دیں" ("Notify client")
  - "موکل کے لیے صوتی نوٹ" ("Voice note for the client")
  - "صرف مطلع کیا گیا موکل عنوان، تاریخ، عدالت، مرحلہ، شیئر شدہ اپڈیٹس اور صوتی نوٹ دیکھ سکے گا۔ نجی نوٹس اور فیس آپ کے پاس رہتے ہیں۔" ("Only the notified client will see the title, date, court, stage, shared updates and voice note. Private notes and fees stay with you.")
  - "مقدمہ محفوظ کریں" ("Save Case")
  - "فارم میں غلطیاں ہیں" ("Fix the highlighted fields")
  - "نشان زدہ خانے درست کریں، پھر محفوظ کریں۔" ("Correct the highlighted fields, then save again.")
- **Admin Overview (Screen 8)** (`lib/features/admin/presentation/admin_overview_screen.dart`), 11:
  - "جائزہ" ("Overview")
  - "لائسنس" ("Licenses")
  - "رپورٹس" ("Reports")
  - "مواد" ("Content")
  - "زیرِ جائزہ وکلا" ("Lawyers pending")
  - "لوڈ نہیں ہو سکا" ("Could not load")
  - "لائسنس کی تصدیق" ("Licence verification")
  - "لائسنس جائزہ کھولیں" ("Open licence review")
  - "رپورٹس کی سروس ابھی منسلک نہیں۔" ("The reports service is not connected yet.")
  - "رپورٹس کھولیں" ("Open reports")
  - "مواد کا جائزہ ابھی منسلک نہیں۔" ("Content review is not connected yet.")
- **Reports and Content (Screen 9)** (`lib/features/admin/presentation/admin_reports_screen.dart`), 24:
  - "رپورٹس اور مواد" ("Reports & Content")
  - "رپورٹس ابھی منسلک نہیں" ("Reports are not connected yet")
  - "رپورٹس کی سروس منسلک ہونے کے بعد یہاں دکھائی دیں گی۔" ("Reports will appear here once the moderation service is connected.")
  - "رپورٹس لوڈ نہیں ہو سکیں" ("Reports could not be loaded")
  - "کوئی رپورٹ نہیں" ("No reports")
  - "ابھی کوئی رپورٹ جمع نہیں ہوئی۔" ("No reports have been submitted.")
  - "مضمون کے خلاصے کا جائزہ" ("Article summary audit")
  - "ہیلپ لائنز" ("Helplines")
  - "ہر کارروائی سرور آڈٹ لاگ میں لکھی جاتی ہے۔" ("Every action is added to the audit log.")
  - "کوئی کھلی رپورٹ نہیں۔" ("No open reports.")
  - "ابھی کوئی بند رپورٹ نہیں۔" ("No closed reports.")
  - "کھلی" ("Open")
  - "کارروائی ہوئی" ("Action taken")
  - "خارج" ("Dismissed")
  - "وکیل معطل کریں؟" ("Suspend this lawyer?")
  - "یہ رپورٹ خارج کریں؟" ("Dismiss this report?")
  - "اس وکیل کو معطل کیا جائے گا۔" ("This lawyer will be suspended.")
  - "یہ رپورٹ بند ہو جائے گی۔" ("This report will be closed without action.")
  - "منسوخ" ("Cancel" / "Cancelled"; also in `lib/features/cases/presentation/new_case_screen.dart`, `lib/features/earnings/presentation/earnings_screen.dart`, `lib/features/lawyer_profile/presentation/lawyer_work_screen.dart`, `lib/features/profile/presentation/citizen_history_screen.dart`)
  - "وکیل معطل کریں" ("Suspend Lawyer")
  - "خارج کریں" ("Dismiss")
  - "یہ کارروائی ابھی منسلک نہیں ہے۔" ("This action is not connected yet."; also in `lib/features/earnings/presentation/earnings_screen.dart`)
  - "کارروائی مکمل نہیں ہو سکی۔ دوبارہ کوشش کریں۔" ("The action could not be completed. Try again.")
  - "ہر کارروائی آڈٹ لاگ میں شامل ہوتی ہے۔" ("Every action is added to the audit log.")
- **Request Sent (Screen 11)** (`lib/features/discovery/presentation/request_sent_screen.dart`), 9:
  - "ایمرجنسی" ("Emergency")
  - "{name} اسے دیکھیں گے۔ آپ ہسٹری میں اس کی حیثیت دیکھ سکیں گے۔" ("{name} will review it. You will see the status in History.")
  - "آپ کا فون نمبر" ("Your phone number")
  - "قبولیت تک پوشیدہ" ("Hidden until accepted")
  - "وکیل درخواست کا جائزہ لیں گے۔" ("The lawyer reviews your request.")
  - "اگر وہ قبول کریں تو آپ انہیں فون کر سکتے ہیں۔" ("If they accept, you can call them.")
  - "آپ واٹس ایپ یا ای میل کے ذریعے دستاویزات شیئر کر سکتے ہیں۔" ("You can share documents through WhatsApp or email.")
  - "ہسٹری میں دیکھیں" ("View in History")
  - "وکلا پر واپس جائیں" ("Back to lawyers")
- **Shared states: offline banner, location off, draft label (Screens 12 to 14)** (`lib/app/widgets/feedback_states.dart`), 7:
  - "آپ آف لائن ہیں۔ وکیل تلاش کرنے کے لیے انٹرنیٹ چاہیے۔" ("You are offline. Lawyer search needs internet.")
  - "لوکیشن بند ہے" ("Location is off")
  - "وکلا دیکھنے کے لیے شہر منتخب کریں۔ اس ورژن میں لوکیشن استعمال نہیں ہوتی، اور آپ کی لوکیشن کبھی محفوظ نہیں ہوتی۔" ("Choose a city to see lawyers. Location is not used in this version, and your location is never saved.")
  - "لوکیشن آن کریں" ("Turn on location")
  - "ابھی منسلک نہیں ہے" ("Not connected yet" / "Opening settings is not connected yet.")
  - "شہر کے ساتھ جاری رکھیں" ("Continue with city")
  - "مسودہ، ابھی قانونی جائزہ نہیں ہوا" ("Draft, not yet legally reviewed")
- **Sign in (S01)** (`lib/features/auth/presentation/authentication_screen.dart`), 3:
  - "آئینی حقوق کے آرٹیکل اردو اور انگریزی میں پڑھیں" ("Read constitutional rights articles in Urdu and English")
  - "پولیس کے روکنے یا گرفتاری پر ہنگامی رہنمائی، اور ہنگامی رابطہ نمبر پر ایس ایم ایس الرٹ" ("Emergency guide for police stops and arrests, with an SMS alert to your emergency contact")
  - "شہر کے لحاظ سے تصدیق شدہ وکلا، بشمول مفت مقدمات قبول کرنے والے وکلا" ("Verified lawyers by city, including lawyers who accept free cases")
- **History (S10)** (`lib/features/profile/presentation/citizen_history_screen.dart`), 7:
  - "مقدمے کی پیش رفت" ("Case progress")
  - "درخواست" ("Request")
  - "کال، واٹس ایپ اور پی ڈی ایف یا ایف آئی آر شیئر کرنا" ("Call, WhatsApp and share a PDF or FIR")
  - "آرٹیکل {number}" ("Art. {number}")
  - "حق ساتھی آپ کی دستاویزات محفوظ نہیں کرتا۔ انہیں اپنے پاس رکھیں اور ایپ سے باہر اپنے وکیل کو دیں۔" ("HaqSathi does not store your documents. Keep them with you and share them with your lawyer outside the app.")
  - "حقوق پوچھیں میں نیا سوال کریں" ("Ask a new question in Ask Rights")
  - "وکلاء ٹیب میں دوسرا وکیل تلاش کریں" ("Find another lawyer in the Lawyers tab")
- **Send Request (S18)** (`lib/features/discovery/presentation/consultation_request_screen.dart`), 5:
  - "اگر وکیل قبول کرے تو میرا فون نمبر شیئر کریں" ("Share my phone number if the lawyer accepts")
  - "آگے کیا ہوگا" ("What happens next"; also in `lib/features/discovery/presentation/report_lawyer_screen.dart`, `lib/features/discovery/presentation/request_sent_screen.dart`)
  - "وکیل کو آپ کی درخواست مل جاتی ہے۔" ("The lawyer receives your request.")
  - "اگر وکیل قبول کر لے تو تاریخچہ میں درخواست قبول شدہ دکھائی دے گی۔" ("If they accept, the request shows as accepted in History.")
  - "وکیل کو کال کرنا، دستاویزات شیئر کرنا اور مزید تفصیل بھیجنا" ("Calling the lawyer, sharing documents and sending more details")
- **Report Lawyer (S20)** (`lib/features/discovery/presentation/report_lawyer_screen.dart`), 3:
  - "منتظم آپ کی شکایت کا جائزہ لیتا ہے۔" ("The admin reviews your report.")
  - "منتظم شکایت خارج کر سکتا ہے یا وکیل کو معطل کر سکتا ہے۔" ("The admin can dismiss it or suspend the lawyer.")
  - "سنگین یا بار بار کی شکایات کو نمایاں کرنا" ("Flagging serious or repeated reports")
- **Localization file (`app_ur.arb`)** (`lib/l10n/app_ur.arb`), 1:
  - "ہنگامی صورت حال نہیں؟ آپ پھر بھی کسی بھی قانونی سوال پر وکیل سے بات کر سکتے ہیں۔" ("No emergency? You can still talk to a lawyer about any legal question.")

### 2026-12-28 Job 8: search, summaries, release content, Emergency Guide, smaller items

- **Scope:** owner's request. No hosted writes. Full report: `build/logs/job_8.md`.
- **Search (FR-6), `c3b8cb4`:** a whole sentence in English, Urdu or Roman Urdu finds the article by its search words.
- **Summaries, `9c5795d`:** corrected against the official text, with a short first sentence. All stay unreviewed drafts.
- **Release content, `b08d59e`:** a release build has only reviewed articles (none yet). The draft file is in the Android debug assets.
- **Emergency Guide (FR-12), `bf545de`:** Urdu drafts of the steps, "What to avoid", and Articles 9, 10, 13 and 14.
- **Smaller items, `ab58e91`:** matched articles on a request (FR-16), request and shared-case counts on the citizen profile (FR-3), rejected lawyers on Admin Overview (FR-37).
- **App verification:** `flutter analyze`: no issues found. `flutter test -j 8`: 1,615 passed, 1 skipped (the development pin check), 0 failed.
- **Debug APK:** built from `ab58e91`, SHA-256 `43184716fdff6de40dc17eba6793f5ea7b5ff3c1d7fdbdfd5e193305cb382384`, not installed.
- **Not checked:** the phone, and a release build (non-debug variants are off).

### 2026-12-27 Job 7: the PRD check, the official text, Listen, verified lawyers, earnings

- **Scope:** owner's request. No hosted writes. Full report: `build/logs/job_7.md`. PRD check: [prd_coverage.md](prd_coverage.md) (`724e815`).
- **Official text (FR-7, FR-9), `8285e9e`:** all 25 articles have the English text and PDF page from the official copy amended up to the 27th Amendment; each card has "Exact text". The second copy named by the owner is the same file, byte for byte, so it is not an independent check.
- **Draft summaries, `8285e9e`:** 13 new ones (8, 9A, 11, 12, 17, 20 to 24, 26 to 28), English and Urdu with keywords, all unreviewed and in [review/legal_review.md](review/legal_review.md). The 12 earlier ones are unchanged; differences from the official text are reported in job_7.md.
- **Listen (FR-8), `9f68c52`:** flutter_tts, in the article sheet. Says when the phone has no voice.
- **Verified lawyers (FR-28), `dc2a5fb`:** list, search and Suspend on the licence review screen.
- **Earnings (FR-25), `fefe3e4`:** average fee and cases by court.
- **FR-39, `11dab18`:** plan only.
- **Build setting, `c5c8f10`:** `kotlin.incremental=false` in `android/gradle.properties`; without it the debug build fails with flutter_tts (pub cache on C:, project on D:).
- **App verification:** `flutter analyze`: no issues found. `flutter test -j 8`: 1,523 passed, 1 skipped (the development pin check), 0 failed.
- **Unreviewed Urdu (my translations), in `docs/review/urdu_review.csv`:** the 13 summaries and their search words, and the texts of Exact text, Listen, verified lawyers and earnings.
- **Debug APK:** built from `c5c8f10`, SHA-256 `8ea2369218be54de743d7672a33a72955f01e873f8a0fdd9ad82b491e540d0de`, not installed.
- **Not checked on the phone:** `build/logs/phone_checks_waiting.md`.

### 2026-12-25 Job 6: the owner's answers of 25 December (committed as `181d0b1` and `1311075`)

- **Scope:** the owner said yes to the eight open questions of job 5. They are in [decisions.md](decisions.md). Full report: `build/logs/job_6.md`.

**Part 1: small changes**

- **Requests:** the third list is "Closed" and has the declined and the cancelled requests, each with its status. A request that one side ended was missing before.
- **Report Lawyer:** after a report, the form says that another one can be sent once the administrator has closed this one. When the form opens, the app asks the server whether the report is still open. Without an answer the form stays locked and offers to check again.
- **Find a lawyer:** "Choose your city" saves the city in the profile and says so, before and after. A city of the list is saved at once, a typed one with "Save city". The profile is read again first, so a name or a number that was changed elsewhere is not replaced.
- **Removed: the "City location preview"** in the filter, with its texts and its Android part. The app does not carry its city data any more, 14 MB. The data file moved to `content/geonames_pk_candidate/`; the list of eight names next to it was a copy of `reviewed_aliases.json` there.
- **Removed: the question history code** that nothing used, with its test and texts.
- **App verification:** `flutter analyze`: no issues found. `flutter test -j 8`: 1,391 passed, 1 skipped (the development pin check), 0 failed.
- **Unreviewed Urdu (my translations), in `docs/review/urdu_review.csv`:** 7 new texts on Requests, Find a lawyer and Report Lawyer. 14 texts of the removed parts are gone from the list.

**Part 2: the hearing line and the notices**

- **Requests:** a cream line for each open case with a hearing in the next 24 hours: "Reminder: Hearing in 2 hours", with the case title and the court. It counts down by the minute. If the cases cannot be loaded, the screen says so and offers to try again.
- **Notices:** the bell is on Find a lawyer, History and Requests. The list shows the last 50, newest first, with a "New" mark, and names no person and no case. Opening a notice goes to History, to Requests or to the application. The list marks what it showed as read, with the server's time; without an answer it stays new. History and Requests load again when a new notice arrives.
- **Found while testing:** Cases could show an old list after Requests had loaded the cases, and History's header did not fit in Urdu with large text. Both are fixed.
- **App verification:** `flutter analyze`: no issues found. `flutter test -j 8`: 1,459 passed, 1 skipped (the development pin check), 0 failed.
- **Unreviewed Urdu (my translations), in `docs/review/urdu_review.csv`:** 19 new texts, under "Notices" and "S03 Lawyer Requests".
- **Not checked on the phone yet (26 December, not connected):** the changes of both parts, the two checks left from job 4 (a second report, and dismissing it), and suspending and reinstating the test lawyer. The debug APK of `1311075` is built.

### 2026-12-24 Job 5: the owner's answers of 24 December (committed as `1a0f099`, `d93884b`, `302886d`, `ddeee2f`, `ce46eb5`, `1adb535` and `4aaee5d`)

- **Scope:** owner's request, in parts. Full report: `build/logs/job_5.md`.

**Part 2: small changes**

- **Emergency Guide:** the helplines are "Ministry of Human Rights, free legal advice: 1099" with "Not open at night", and "Police emergency: 15". The note that they are not verified is gone; the sources are in `docs/review/helplines.md`. "Not connected yet" by the location link is gone.
- **Find a lawyer:** the "Location is off" card is gone. Without a city in the profile there is a small "Choose your city" field. It puts lawyers of that city first; it does not hide the others and is not saved. (It is saved in the profile since job 6.)
- **History:** a request shows the lawyer's name, "no name given", or "not listed now". A shared phone number has a "Call" button on both sides; it opens the phone app and never calls by itself.
- **Earnings:** "Money by month" and "Cases by type".
- **Gone:** the lines about voice notes, "Family Alert" and "Delete question history" in Profile, the "Review checklist" in the licence review, the questions figures in Admin, "Saved question" in History, and "Open a request to see the situation…" on Requests.
- **Request Sent, step 3:** "Share documents directly with your lawyer, outside the app."
- **Recent apps:** from Android 13 on, the recent-apps view shows no picture of the app, for all screens. Screenshots stay possible. Older Android has no such switch.
- **Dark mode:** the phone's button bar is dark too.
- **Kept, not used any more:** `question_history_controller.dart`, `question_history_repository.dart` and their texts. Deleted in job 6.
- **App verification:** `flutter analyze`: no issues found. `flutter test -j 8`: 1,248 passed, 1 skipped (the development pin check), 0 failed.
- **Unreviewed Urdu (my translations), all in `docs/review/urdu_review.csv`:** the new texts of the screens above, and the Urdu names of the 28 cities, keys `cities.…`.

**Part 3: end a request, suspensions, the lawyer list, article counts**

- **Server (migration `20261224213000`),** applied to the dev project on 2026-12-24 after [run 4](https://github.com/huzaifawaheed10/HAQ-SATHI/actions/runs/51619945609) passed: all database tests, the undo script and a second apply. Before and after were compared: 4 new functions, 3 changed and 1 closed to guests, 1 new table, and 4 tables closed to guests. Nothing else changed. To undo it: `supabase/undo/end_request_and_counts.sql`, a hosted write that needs the owner's approval.
- **End request:** on an accepted request without a case, both people see "End request", which asks first. The request becomes "Cancelled", phone sharing goes off, and the server writes a notice for the other person (shown in the app since job 6). It works without a current consent, as switching sharing off does.
- **Suspension:** it switches phone sharing off on all of the lawyer's requests, on both sides. Lifting it does not switch it on again, and nobody can share while it lasts.
- **The lawyer list and profiles** can only be read by people who are signed in. The app already asked for that; now the server does too.
- **Article counts:** opening an article in Ask Rights adds one to the count of that article and day. No account, question or time is stored. At most 200 a day are counted for each article: a limit for each person would need a list of who opened what. Admin Overview shows the ten most opened of the last 30 days, and only those with five or more. The privacy sentence is on Profile & Settings.
- **Database tests:** 57 more, 386 in all. 19 rules were each taken out once, and the tests noticed every one.
- **App verification:** `flutter analyze`: no issues found. `flutter test -j 8`: 1,259 passed, 1 skipped (the development pin check), 0 failed.

**Part 4: sharing a case, suspended lawyers, a list of cities, hearing reminders**

- **Sharing a case:** an accepted request has the button "New case from this request". Only there can "Notify client" be switched on; it is off at first. Saving asks once more, with the client's name and what they will see. The server offers no way to share a case later, and New Case says so.
- **On a shared case** the lawyer can move the stage, write updates, mark the fee as paid and set a reminder, as on a private one. An update reaches the client only if "Visible to client" is switched on for it; it is off at first. "View updates" marks those the client can see.
- **Stop sharing** gives the approved warning first. The client keeps what was shared before, and nothing new arrives. When the answer is lost, the app checks before it says that sharing has stopped.
- **Suspended lawyers:** under the licence applications, with the name, the licence number and the reason for the suspension. "Reinstate" needs a reason and has the switch "Show in Find a lawyer again", off at first. A lawyer without the current consent can come back but not be listed, and the app says so.
- **Cities:** both profiles, the filter and "Choose your city" offer the 28 cities of the owner's list, and "Other city" for typing. A city is stored by its English name, also when it is typed in Urdu, and shown in the language of the app. Older profiles that hold the Urdu name are found and sorted correctly without a change to their data.
- **Hearing reminders:** the reminder of a case is saved on the server as before. The phone sets one notification a day before the hearing, for every open case of the lawyer that has one, each time Cases is loaded. So a new phone gets them too. They are set again after a restart, and taken away at sign-out.
  - The notification says only "You have a hearing soon. Open HaqSathi to see your cases.", never a name, a title or a time.
  - The permission is asked for when a reminder is set, never at the start. Without it the case is saved all the same, and its card says that this phone cannot remind the lawyer.
  - The app does not ask for exact alarms, so Android may show a reminder somewhat late.
- **New packages, approved by the owner:** `flutter_local_notifications` 23.2.0, and `timezone` 0.11.2, which it needs for the time. No other package changed. The app is now compiled against Android 17 (SDK 37), because the package asks for it. The Android versions it runs on did not change.
- **App verification:** `flutter analyze`: no issues found. `flutter test -j 8`: 1,298 passed, 1 skipped (the development pin check), 0 failed.
- **Unreviewed Urdu (my translations), all in `docs/review/urdu_review.csv`:** 42 new texts, on Cases, New Case, Requests, the licence review and the Suspend question.

**Part 5: phone check (2026-12-25, 00:43 to 01:18)**

- **Installed:** the debug APK of `ce46eb5`, SHA-256 `3acd7a3d18ce1f5d5915a6ff80e9102e975a52a72edab6aa24dc676e4684933a`, the same on the phone.
- **Installed after the checks,** with the fix below: the debug APK of `4aaee5d`, SHA-256 `78406153fabcc5e9f20445779d22c8c882014f90b0f7d797a57ae9bf7d2ab722`, the same on the phone. The owner's session and History were still there.
- **A private case:** saved, one update posted and listed, and moved from Filed to Hearing. The date picker in Urdu fits; its weekday letters are English, which comes from Flutter.
- **A shared case:** made from the accepted test request, with "Notify client" on. The question before sharing named the client. The citizen saw the case and its update in History, and "End request" was gone, because the request has a case now.
- **Stop sharing:** the approved warning, then "Sharing was stopped…" on the lawyer's card and "Future sharing withdrawn" in the citizen's History, which keeps the case and the update.
- **The reminder:** Android asked for the notification permission at the first reminder, not earlier. The phone then held one alarm, exactly one day before the hearing, with a window of one hour and no exact alarm. It was gone after the sign-out and back after the next sign-in. The notification itself has not been seen yet: it is due on 2026-12-30.
- **The new look,** "Choose your city", the lawyer's name in History, the privacy sentence and the dark button bar of the phone: seen in dark mode, in English.
- **On the server, reading only:** each step arrived as it should, and phone sharing stayed off.
- **Found and fixed:** the lawyer's card counted the progress of a case differently from the server and the design (17% for Filed, 33% for Hearing). Lawyer and client read the same figure now: 0, 20, 40, 60, 80 and 100% (`4aaee5d`). `flutter analyze`: no issues found. `flutter test -j 8`: 1,347 passed, 1 skipped, 0 failed.
- **Not possible:** a new report about the test lawyer, and so its dismissal, because the form stays locked after the first report (see "Fix" above). The empty picture in the recent-apps view was not checked, because a screenshot of it would show the owner's other apps.
- **As a guest, reading only:** the lawyer list, their practice areas, languages and courts are refused, and so are the new functions. The category names can still be read.

**Part 6: the look of the design**

- **White cards:** cards, sheets, dialogs, menus and the bottom bar are white with the design's thin line, and #15221C in dark mode. They had a light green tint. The bottom bar has the design's line on top and reaches the end of the screen.
- **Heading font:** the titles of screens, parts and cards are in Plus Jakarta Sans, bold. All of it comes from the theme, so a new screen gets it by itself.
- **Boxed fields:** every field is a box with round corners. Send Request and Report Lawyer had underlined ones.
- **Left as they are,** because they were not part of the decision: round buttons, the heading pills, the colour of the Emergency tab.
- **Found by the design tests, and fixed:** in Urdu, a case title that starts with a number was drawn in the wrong order in the update sheet and in the questions about a case, and a chosen hearing time was drawn as "PM 10:48".
- **Send Request, step 3** said that calling the lawyer is not connected yet. That was no longer true. It has the sentence of Request Sent now.
- **Design tests:** the checks of the approve and the reject question had stopped opening them. They fail now if their question does not open. New: "Reinstate", "End request", "Stop sharing", the question before a case is shared, an update for the client, and the rule that every field is a box. All frames run in English and Urdu, light and dark, at two text sizes.
- **App verification:** `flutter analyze`: no issues found. `flutter test -j 8`: 1,341 passed, 1 skipped (the development pin check), 0 failed.

### 2026-12-24 Job 4: the name on the lawyer application, and two small faults (committed as `e44cfa1`, `5de8640` and `490fe7f`)

- **Scope:** owner's request, in approved steps. Full report: `build/logs/job_4.md`.
- **The name on the application:** the form has a required "Full name" field, filled in from the profile if a name is saved. Under it stands "You cannot change this name during review or after approval." The name goes in the same call as the licence and the bar council, so either all are saved or nothing.
- **Server (migration `20261224193000`):** the call without a name is removed. An application and an approval without a name are refused. A name has 1 to 120 characters on one line, with at least one letter; Urdu names are fine. Rejecting an application without a name still works, so the applicant can add one and apply again.
- **Licence review:** without a name, "Approve and publish profile" is switched off, and a text says to reject the application with a reason.
- **My Profile** is read again after an application. Otherwise its next save would have replaced the new name with the old one.
- **Database tests:** 35 new ones, 329 in all. Each rule was taken away once, and the tests noticed it every time. The workflow now also checks that every undo script brings back exactly the schema from before its migration. [Run 3](https://github.com/huzaifawaheed10/HAQ-SATHI/actions/runs/51608075537) passed.
- **Dev project:** applied with `supabase db push`. Read-only checks before and after: one new helper function, the application call replaced, the review function changed, nothing else. All seven migrations match the local files. To undo it: `supabase/undo/lawyer_application_name.sql`, a hosted write that needs the owner's approval.
- **The lawyer test account had no name,** because it was approved before this rule. The owner approved one write on the dev project, and it is called "Test Lawyer" now.
- **App verification:** `flutter analyze`: no issues found. `flutter test -j 8`: 1,242 passed, 1 skipped (the development pin check), 0 failed. Debug APK of `490fe7f`: SHA-256 `eaadef11982a4059a37a56ff50933bbd84d21c20bb8c8865e782ac520238dbab`.
- **Phone (2026-12-24, evening):** the APK is installed, with the same SHA-256.
  - The emergency number was saved, and "Open Pre-Filled SMS" appeared on the Emergency Guide: passed. It was not pressed.
  - Reporting the test lawyer: blocked. The app remembers on the phone that this account has reported this lawyer before, and keeps the form locked with "Report sent.", although that report is closed. So there was no new report for the admin to dismiss either. The same two steps passed in round 3.
  - The lawyer's private case: open. The phone went out of reach.
- **Unreviewed Urdu (my translations), also in `docs/review/urdu_review.csv`:**
  - "پورا نام" ("Full name")
  - "جائزے کے دوران یا منظوری کے بعد آپ یہ نام تبدیل نہیں کر سکتے۔" ("You cannot change this name during review or after approval.")
  - "اپنا پورا نام حروف میں، ایک ہی سطر پر لکھیں۔ زیادہ سے زیادہ 120 حروف۔" ("Enter your full name in letters, on one line and with at most 120 characters.")
  - "نام کے بغیر یہ درخواست منظور نہیں ہو سکتی۔ اسے وجہ کے ساتھ مسترد کریں تاکہ درخواست گزار نام شامل کر سکے۔" ("Without a name this application cannot be approved. Reject it with a reason, so that the applicant can add the name.")
  - Changed: "منتظم کے جائزے کے لیے اپنا پورا نام، لائسنس نمبر اور بار کونسل جمع کرائیں۔ منظوری تک آپ شہری رہیں گے۔" (the first sentence of the form, now with the full name)

### 2026-12-24 Job 3: the date picker, and phone sharing on the phone (committed as `9256356` and `af51b28`)

- **Scope:** owner's request, in approved steps. Full report: `build/logs/job_3.md`.
- **The date picker's headline (`9256356`):** see "Fix" above. `flutter analyze`: no issues found. `flutter test`, in two halves at the same time: 1,227 passed, 1 skipped (the development pin check), none failed. Not checked on the phone, which still has the build of `8a51898`.
- **Phone sharing on the phone (18:19 to 18:57), through the app only,** with the debug APK of `8a51898`. Hosted writes, all approved by the owner: a made-up phone number in each of the two profiles, one practice area (Criminal) for the lawyer test account, one request with the text "TEST REQUEST", its acceptance, and each side's switch on and off. City and Available were already set. After every step, a read-only query showed the same state on the server as the phone did:
  - before the acceptance, the request card has no phone number section;
  - after it, sharing was off on both sides (the citizen's side was read on the server first, and seen on the phone one step later);
  - the lawyer switched on: the citizen saw the lawyer's number, and the lawyer did not see the citizen's;
  - the citizen switched on: each saw the other's number; in Urdu, looked at on the citizen's side, its digits were in the right order;
  - the lawyer switched off, then the citizen: each time the other side read "Not shared", and the own switch of the other side stayed as it was.
- **Also seen there:** the New, Accepted and Declined filters with a request; the lawyer's own card with one chosen area; Find a lawyer with a city and a practice area, which lists the lawyer.
- **Left on the dev project:** the accepted test request, with sharing off, and the two made-up numbers.
- **Found, not fixed:** two small points, listed under "Fix" above.

### 2026-12-24 Database job 2: tests on GitHub, admin figures and phone sharing on the dev project (committed as `6637231`, `e32ab3a` and `8a51898`)

- **Scope:** owner's request, in nine approved steps. Full report: `build/logs/database_job_2.md`.
- **Database tests on GitHub:** `.github/workflows/database-tests.yml` builds the database from the migrations on GitHub's own machine, with Supabase CLI 3.6.0 from `package-lock.json`. It uses no secrets, may only read the repository, connects to no hosted project and stops after 20 minutes. A push to `feature/authentication` that changes database files starts it. [Run 1](https://github.com/huzaifawaheed10/HAQ-SATHI/actions/runs/51418726190) passed at the first try, in about a minute:
  - the 247 existing tests, on the four existing migrations;
  - all 294 tests, with both drafts applied;
  - the undo script of each draft: the schema was the same as before the drafts;
  - both applied again: the schema was the same as the first time, and all 294 tests passed again.
- **Since `8a51898`** the workflow starts with all six migrations, undoes the two newest and applies them again. Results: [Database tests](https://github.com/huzaifawaheed10/HAQ-SATHI/actions/workflows/database-tests.yml).
- **Dev project:** `20261223193000` (admin figures) and `20261223193100` (phone sharing) were applied with `supabase db push`. Read-only checks before and after: five new functions, one constraint and one trigger, nothing else changed. All six migrations match the local files, and row-level security is on for all 22 tables. Someone who is not signed in cannot call the new functions.
- **One rule changed with it:** a request can no longer be sent with a shared number; sharing starts only after the lawyer has accepted. The app always sent requests without one. `core_rls_workflows_test.sql` changed with the rule: three values, and one more check (213 instead of 212).
- **Practice area renamed on the dev project:** "Rights" is now "Constitutional and human rights". The Urdu was already آئینی اور انسانی حقوق, so the two names now say the same. At 360 dp the chip fits on one line: 250 dp wide in English and 145 dp in Urdu.
- **Two faults from the first database job fixed (`e32ab3a`):** the order of the category chips, and the lawyer's own card. Seven new tests.
- **On the phone (2026-12-24, 00:36 to 00:53, looking only):** the debug APK of `8a51898`, SHA-256 `c1e0c8998986daabde6f06e51fb208b9b169c039f71aba9eab9aa8703109294e`, the same on the phone. All 12 chips run from A to Z on Find a lawyer, in its filter sheet and in the lawyer's profile editor, with the new name on one line; in Urdu checked on Find a lawyer and in the editor. The card of the lawyer test account lists no area, because that lawyer has chosen none; that it lists exactly the chosen ones is covered by tests only. Admin Overview shows its six figures in both languages. Phone sharing: BLOCKED, as it needs an accepted request.
- **Verification:** `flutter analyze`: no issues found. `flutter test`, in two halves at the same time: 1,217 passed, 1 skipped (the development pin check), **6 failed**. The six are the date picker tests under "Fix" above; on this day they fail on the commit before this job too.
- **To undo it:** `supabase/undo/` has one script for each of the two migrations. Running them on the dev project is a hosted write, so it needs the owner's approval.

### 2026-12-23 Database job: practice areas (dev project only, no code changed)

- **Scope:** owner's request. It approved testing the SQL drafts on a local database, applying them if every test passed, adding the practice areas, and a look on the phone. Full report: `build/logs/database_job.md`.
- **Local database and drafts: skipped.** Docker is not installed on this computer, so no database test was run, no undo script was written and no draft was applied. The admin figures and phone sharing still say "Not connected yet".
- **Practice areas:** 12 rows added to `practice_areas`, in one statement that works only on an empty table. Nothing else in the database changed. Where the design's category chips have a name, the English name is the design's: Criminal, Family, Property, Labour, Tax, and Rights for "Constitutional and human rights". The design's chips have no name for the other six, so those keep the owner's name.
- **On the phone (23:36 to 23:50, looking only):** all 12 chips show on Find a lawyer and in its filter sheet, on Find a lawyer also in Urdu, and in the lawyer's profile editor in both languages. Choosing "Criminal" filters the list: no lawyer has chosen an area yet, so none is listed. Admin Overview was not opened, because its figures need the draft.
- **Found there, not fixed, because app code was not part of the request:** the chips run from Z to A, and a lawyer's own card on Requests lists every area. Both are under "Fix" above.
- **Verification:** `flutter analyze`: no issues found; `flutter test -j 8`: 1,216 passed, 1 skipped, 0 failed. The debug APK is still the one built from `9e2290a`, and the phone has the same file.
- **Unreviewed Urdu (the owner's list). These names are in the database, so they are not in `docs/review/urdu_review.csv`:**
  - فوجداری قانون ("Criminal")
  - ضمانت اور گرفتاری ("Bail and arrest")
  - عائلی قانون ("Family")
  - جائیداد اور زمین ("Property")
  - دیوانی مقدمات ("Civil cases")
  - لیبر اور ملازمت ("Labour")
  - صارفین کے حقوق ("Consumer rights")
  - سائبر کرائم ("Cybercrime")
  - آئینی اور انسانی حقوق ("Rights")
  - خواتین کے حقوق اور ہراسانی ("Women's rights and harassment")
  - ٹیکس ("Tax")
  - کاروباری اور کمپنی قانون ("Business and company law")
  - For the reviewer: New Case calls Family "خاندانی", and this list "عائلی قانون". The Urdu for "Rights" says more than the English: "constitutional and human rights".

### 2026-12-23 Night job (committed as `715709d`, `161aa3b`, `944ef47`, `c882662`, `12ae12e`, `6ac4c6a`, `deeb2f2`, `300b165`, `d6ef3fa` and `9e2290a`)

- **Scope:** owner's request for a job in eight parts while away. Full report: `build/logs/night_2026-12-23.md`. Nothing was written to the hosted database, and new SQL stays a draft.
- **Back and unsaved forms (Part 2, `715709d`):** Back returns to the screen before, also after a bottom tab. Each tab used to close the app. Only the first screen of the account closes it: Find a lawyer, Requests, Admin Console, the application status of an applicant, or the start, consent and account screens before there is a home tab. The rule is in one place (`LeaveScope`, used by `EntryPage`).
  - A form with something in it asks before Back, a bottom tab, Sign out or a tap outside drops it (`UnsavedEntries`): New Case, Send Request, Report Lawyer, both profiles, the lawyer application, a case update, and the admin's reason for a report or a rejection. The two sheets with a text field can no longer be dragged away, and have a Close button.
  - The admin's licence review and reports open over the overview, so Back returns to the same tab with new figures.
  - `test/app/journeys_test.dart` follows a citizen, a lawyer and an admin through the whole app with fakes. `back_navigation_test.dart` and `unsaved_entries_test.dart` hold the rules; 47 of their 58 tests failed before the change.
- **Phone sharing (Part 3, `161aa3b`):** once a lawyer has accepted a request, each person can share their own phone number on it, for that request only. It is off until they switch it on. The switch is on the accepted card in the citizen's History and in the lawyer's Requests. What it shows always comes from the server: after a lost answer the app asks what is true, and claims nothing when it cannot.
  - **Not connected yet:** the server cannot switch sharing on. The draft is `supabase/drafts/phone_sharing.sql`, with 36 database tests in `phone_sharing_test.sql`. They have not been run, as there is no local database here. Until it is applied, the card says "Not connected yet".
  - The draft also switches both numbers off when every case made from the request is closed, and refuses a number on a request that is not accepted. Switching off uses `withdraw_my_phone_sharing`, which exists. Nothing writes a number to a log or the audit trail.
  - The screen says that the other person may have saved the number. The number is hidden while it is checked again, and it is checked when the app comes back to the front.
  - Send Request and Request Sent no longer say that acceptance shows the number or allows a call.
  - An accepted request without a case has no end yet, so sharing on it ends only when its owner switches it off. That is a question for the owner.
- **City-first sorting (Part 4, replaces distance sorting, `944ef47`):** with a city in the citizen's profile, Find a lawyer shows the lawyers of that city first, then the others, then those without a city, each group by name as before. "Lawyers in … appear first." says so. Without a city nothing changes. No location, permission or distance is used.
  - The server cannot put one city first, so the app reads a short list (id and city) of every match, orders it, and reads the shown page in full. That is one more small read per page, and only with a city.
  - The list waits for the profile, so its order does not change after it has appeared. If the profile cannot be loaded, the order is by name.
  - Cities are compared as written, apart from capital letters and spaces around them. "پشاور" and "Peshawar" count as two cities.
- **When things go wrong (Part 5, `c882662`, `12ae12e`):** every screen that loads or saves was checked with slow internet, no internet, a server error and an ended session.
  - A connection attempt ends after 15 seconds (`lib/core/network/request_limit.dart`). The SDK's own limit counts only once it is connected.
  - Coming back without internet, a session that runs out while offline, and a renewed session keep the screen and the typed text. Only a server that refuses the account or ended the session ends access.
  - After a failed save the app says what the server holds: not sent, saved in part, or not confirmed with a way to check. Send Request cannot arrive twice, and Report Lawyer no longer stays locked.
  - All 15 screens that load data show progress, a message and "Try again" (`test/app/failed_loads_test.dart`).
  - The Emergency Guide says so when no phone or SMS app opens.
- **Security and privacy (Part 6, `6ac4c6a`):** the migrations, the app and the Android settings were reviewed. The findings are in the owner's local report. Changed in the app: private fields tell the keyboard not to learn from them, no build takes part in backups or phone-to-phone copies, and an error from the SDK no longer ends the session on the screen.
- **Documents (Part 7, `deeb2f2`):** `README.md` rewritten for someone new to the project, `docs/release_checklist.md` (what must happen before a release) and `docs/decisions.md` (voice notes, withdrawing a shared case, "Most searched articles", lifting a suspension, each with options and a recommendation; nothing of it is built). `docs/review/urdu_review.csv` now holds all 627 Urdu texts.
- **Last look (Part 8, `300b165`, `d6ef3fa`):** the citizen's profile said that a lawyer's acceptance is enough to share the number, and that questions are stored. Neither is true, so both sentences are corrected. Android 16 passes Back on only when the app asks for it, and otherwise closes the app; a test now checks this on every tab (`getsBack` in `test/support/app_harness.dart`).
- **Found on the phone and fixed (`9e2290a`):** Back on the admin's Licenses, Reports or Content tab closed the app. These are tabs inside one screen, so Back now goes through them to Overview (`LeaveScope.backInside`). Two tests cover it, and it was seen on the phone.
- **On the phone (2026-12-23, 22:54 to 23:26, debug builds of `d6ef3fa` and `9e2290a`, looking only):** Back through the tabs and out of the app, the question on a half-typed request, the text after leaving the app, the keyboard's "do not learn" flag, Urdu on Emergency and Lawyers, the profile's two sentences, Cases, Earnings and Admin Overview are right. No crash and no Flutter error in the log.
- **Verification:** `flutter analyze`: no issues found; `flutter test`: 1,216 passed, 1 skipped, 0 failed; debug APK built from `9e2290a` (SHA-256 `4a958a0664ff055b9dbe7ba98dd0b1fd8cf05cecb941e90a5dc40978f0d78635`). The same file is on the phone. The database tests of the drafts have not been run.
- **Unreviewed Urdu (my translations):**
  - درج کی ہوئی معلومات ترک کریں؟
  - فون نمبر
  - وکیل کا فون نمبر / شہری کا فون نمبر
  - شیئر نہیں کیا گیا
  - میرا فون نمبر اس وکیل کے ساتھ شیئر کریں / میرا فون نمبر اس شہری کے ساتھ شیئر کریں
  - صرف یہی وکیل اسے دیکھ سکتا ہے، اور صرف اس درخواست کے لیے۔ آپ اسے کسی بھی وقت بند کر سکتے ہیں، اور درخواست ختم ہونے پر یہ خود بند ہو جاتا ہے۔ ممکن ہے وکیل تب تک اسے محفوظ کر چکا ہو۔ (the same with شہری)
  - پہلے اپنی پروفائل میں اپنا فون نمبر محفوظ کریں۔
  - تبدیل نہیں ہوا۔ دوبارہ کوشش کریں۔
  - یہ درخواست ختم ہو چکی ہے، اس لیے فون نمبر اب شیئر نہیں ہوتے۔
  - فون نمبر کی شیئرنگ لوڈ نہیں ہو سکی۔
  - تصدیق نہیں ہو سکی کہ آپ کا نمبر شیئر ہے یا نہیں۔
  - یہ پوشیدہ رہے گا، جب تک وکیل کے قبول کرنے کے بعد آپ خود اسے شیئر نہ کریں۔
  - آپ کے شیئر کرنے تک پوشیدہ
  - اگر وہ قبول کریں تو آپ دونوں اپنا اپنا فون نمبر شیئر کر سکتے ہیں۔
  - {شہر} کے وکلا پہلے دکھائے جاتے ہیں۔
  - کچھ اعداد لوڈ نہیں ہو سکے۔ کنکشن دیکھیں اور دوبارہ کوشش کریں۔
  - معلوم نہیں ہو سکا کہ آپ کی پچھلی درخواست پہنچی یا نہیں۔ کنکشن دیکھیں اور دوبارہ کوشش کریں۔
  - درخواست نہیں بھیجی گئی۔ ممکن ہے یہ وکیل ابھی درخواستیں نہ لے رہے ہوں۔ آپ کی تحریر موجود ہے۔
  - تصدیق نہیں ہو سکی کہ آپ کی درخواست بھیجی گئی۔ آپ کی تحریر موجود ہے۔ کنکشن دیکھیں اور دوبارہ بھیجیں۔ درخواست دو بار نہیں پہنچے گی۔
  - آپ کی پہلی درخواست پہنچ چکی تھی۔ وکیل کو وہی تحریر نظر آتی ہے جو آپ نے پہلے بھیجی تھی۔ یہ تحریر نہیں بھیجی گئی۔
  - شکایت نہیں بھیجی گئی۔ آپ کی تحریر موجود ہے۔ دوبارہ کوشش کریں۔
  - تصدیق نہیں ہو سکی۔ ممکن ہے شکایت بھیجی جا چکی ہو۔ دوبارہ بھیجنے سے پہلے شکایت چیک کریں۔
  - اب بھی تصدیق نہیں ہو سکی۔ کنکشن دیکھیں، پھر شکایت دوبارہ چیک کریں۔
  - شکایت نہیں بھیجی گئی۔ یہ منتظم تک نہیں پہنچی، اس لیے آپ دوبارہ بھیج سکتے ہیں۔
  - شکایت چیک کریں
  - فون ایپ نہیں کھل سکی۔ {نمبر} خود ڈائل کریں۔
  - تمام تبدیلیاں محفوظ نہیں ہوئیں۔ آپ کی تحریر موجود ہے۔ دوبارہ محفوظ کریں۔
  - دفتر کا مقام تبدیل نہیں ہوا۔ دوبارہ کوشش کریں۔
  - تصدیق نہیں ہو سکی کہ سب کچھ محفوظ ہوا۔ کنکشن دیکھیں، پھر دوبارہ چیک کریں۔
  - دوبارہ چیک کریں
  - وکیل اسے درخواست قبول کرنے کے بعد بھی صرف تب دیکھ سکتا ہے جب آپ اسے شیئر کریں۔
  - محفوظ: آپ کی پروفائل، درخواستیں اور شکایات۔ محفوظ نہیں: آپ کے سوالات اور آپ کا مقام۔

### 2026-12-23 Away job: lawyer fees, admin figures, design check, review sheets (committed as `e28fd32`, `44f7484`, `2976570`, `7eefa68`, `2cf9578` and `75b57d6`)

- **Scope:** owner's request for a job in six parts while away. Full report with the stub list, the table of all 25 screens and the open questions: `build/logs/away_2026-12-23.md`. Nothing was written to the hosted database.
- **Lawyer fees (`e28fd32`):** Earnings reads the fees of the lawyer's own cases through `get_my_cases`. "This month" follows Pakistan's calendar: a payment counts in the month it was received, any other fee in the month its case was added. "Mark Paid" calls `mark_case_paid`. It cannot be undone, so it asks first; success shows only after the server confirms, and an unconfirmed payment must be checked before another try. Cases shows the fee on private cards and the hearings still to come.
- **Admin figures (`44f7484`):** the app asks for the six figures and says "Not connected yet" while the server does not know the function. Drafts: `supabase/drafts/admin_overview_counts.sql` and `admin_overview_counts_test.sql` (10 tests, not run). The function returns counts only, and only to an active administrator with current consent. Also fixed: the Licenses tab said "Loading applications" for ever when the count could not be loaded.
- **Design check (`2976570`, `2cf9578`, `75b57d6`):** `test/design_frames_test.dart` shows every frame S01 to S25, and what opens over them, on a 360 dp phone in English and Urdu, light and dark, at normal and 1.3 text size. It checks that nothing overflows or is cut off, that everything can be tapped in 48 dp, that letters keep clear of borders, and that English text keeps its order in Urdu.
  - **Fixed on every screen:** Urdu line height 2, as in the design, and the size of the EN / اردو switch.
  - **Fixed on single screens:** reading order of numbers, dates and English text, the offline notice in dark mode, field labels that ended in dots, and gaps on 12 screens.
  - **Repaired:** the first of these commits broke the date and time pickers in Urdu. They have Material's own line heights again (`AppTheme.picker`).
  - **Seen, not changed:** card tint, button shape, heading font on cards, underlined fields on S18 and S20, heading pills, the colour of the Emergency tab. The owner decides.
- **Review sheets (`7eefa68`):** `docs/review/urdu_review.csv` (602 texts) and `docs/review/legal_review.md` (12 articles, 7 Emergency Guide lines). Both are copied from the app by script.
- **Verification:** `flutter analyze`: no issues found; `flutter test -j 8`: 880 passed, 1 skipped (the development pin check), 0 failed; debug APK built from `75b57d6` (SHA-256 `41e0d6898f65543a535d97f79d6b7f413f054c2f51e0906da1d9b11507fdf08e`). Each fix was undone on purpose, or its test was seen failing first. Not checked on the phone: it was offline.
- **Unreviewed Urdu (my translations), 8, all in the lawyer fees part:**
  - فیس:
  - {amount} وصول ہونے کے طور پر درج ہوگا۔ یہ واپس نہیں کیا جا سکتا۔
  - فیس ادا شدہ درج ہو گئی۔
  - کارروائی نہیں ہوئی۔ ادائیگی درج نہیں ہوئی۔ دوبارہ کوشش کریں۔
  - تصدیق نہیں ہو سکی۔ ممکن ہے ادائیگی درج ہو چکی ہو۔ دوبارہ کوشش سے پہلے مقدمہ چیک کریں۔
  - کارروائی نہیں ہوئی۔ فیس ابھی ادا شدہ نہیں، اس لیے آپ دوبارہ کوشش کر سکتے ہیں۔
  - کارروائی نہیں ہوئی۔ یہ فیس پہلے ہی ادا شدہ درج ہے۔
  - کوئی آنے والی سماعت نہیں۔

### 2026-12-23 Round 4: reading the saved updates of a private case (committed as `2135708`)

- **Scope:** owner's request. The design has no list of saved updates, so it is a simple list opened from the case card. The backend could already do this: a verified, active lawyer with current consent may read their own rows in `case_updates`. No SQL was needed, and nothing was written to the hosted database. Full report: `build/logs/round4_2026-12-23.md`.
- **Cases (`case_actions.dart`):** the card of a private case has "View updates", also when the case is closed. It opens a sheet with the updates, newest first, each with its date and time. It has a loading bar, "No updates yet." and an error with "Try again".
  - The list is read each time it opens, so a new update appears only once the server has it.
  - It shows the newest 100 updates, and says so when it is full.
  - The sheet has a handle, because a long list fills the screen.
  - Shared cases are unchanged.
- **Repository (`case_progress_repository.dart`):** `savedUpdates` reads with the lawyer's own session, without retries and with a 15 s timeout. A lawyer who has lost access gets no rows and no error, so an empty answer counts only when the case itself can still be read. One unreadable row fails the list. Update text is never logged or put in a URL.
- **Dates:** the hearing date and the update dates share one function, `caseDateLabel`, which keeps an English date in one piece in Urdu.
- **Checked only, nothing built: lifting a suspension.** `admin_reinstate_lawyer` is deployed in the dev project with the same code as the repo. It needs a reason and a choice whether to list the lawyer again. The app has no list of suspended lawyers, no button and no call to it, and the lawyer gets no notification.
- **Tests (13 new; fakes only):** `supabase_case_progress_repository_test.dart` (25, was 20) and `case_actions_test.dart` (33, was 25). 21 safeguards were removed one at a time in a copy of the project, and the tests failed every time.
- **Verification:** `dart format` on the 8 changed Dart files (no changes left); `flutter analyze`: no issues found; `flutter test -j 8`: 476 passed, 1 skipped (the development pin check), 0 failed; `flutter build apk --debug --dart-define-from-file=supabase.local.json`: built.
- **Phone (looking only):** the debug APK (SHA-256 `353ddf2e1d29b1d2faa16431b032d00b47465b5a551361d8ddfb573c560ee440`) was installed, and the hash on the phone matches. As the lawyer test account, Cases loads and "View updates" lists the update saved in the real-data test, with the date the database holds. As the admin test account, the Reports tab on Admin Overview shows its new text. No crash, ANR or Flutter error. The owner account is signed in again. Screenshots: `build/logs/phone_shots/round4/`.
- **Unreviewed Urdu (my translations), 4:**
  - اپڈیٹس دیکھیں
  - مقدمے کی اپڈیٹس
  - ابھی کوئی اپڈیٹ نہیں۔
  - اس فہرست میں تازہ ترین {count} اپڈیٹس ہیں۔

### 2026-12-23 Round 3: Admin Reports and private-case actions (committed as `87cba3c`, `fb85b16` and `104e872`)

- **Scope:** owner's request, on top of `619a815`: small fixes (Part A), Admin Reports on the real backend (Part B), and the two quick actions on private cases (Part C). Two small fixes were added before the commit: the Reports tab text on Admin Overview, and the hearing date in Urdu. Building it wrote nothing to the hosted database; the phone test with real data did (see the end of this entry). No backend function or access rule was missing, so there is no draft SQL. Full report: `build/logs/round3_2026-12-23.md`.
- **Lawyer Requests and Cases (`lawyer_work_screen.dart`):**
  - The retry button uses the shared `retry` string, "Try again".
  - The New, Accepted and Declined labels are laid out as wide as the widest one, as on the Admin tabs, so they shrink together. At the phone's size with one-digit counts, the English labels were 20.0, 19.4 and 19.9 dp tall; now all three are 19.2 dp. Urdu was already even (24 dp).
- **This file:** Screens 4 to 9 and 12 to 14 now name their commits, matched with `git log` and each commit's files. Five other lines with the same stale claim were corrected too. One phrase could not be matched: the "retry and uncertain-submit logic" in the Screen 11 entry is in the committed code, but has no commit of its own.
- **Admin Reports:**
  - **Loading (`report_moderation_repository.dart`):** the access rule on `reports` lets an active admin with current consent read every report, so the app reads the table directly; there is no list function. Open reports come first. Names come from `admin_get_lawyer_applications`, because a suspended lawyer's public profile is hidden from admins too. One unreadable row fails the whole list instead of leaving a report out.
  - **Dismiss and Suspend Lawyer (`admin_reports_screen.dart`):** both call `admin_resolve_report` with a reason of 1 to 1000 characters, after a confirmation. The suspend confirmation names the lawyer and says what the function does: the lawyer leaves Find a lawyer, loses access to cases and requests, unanswered requests are cancelled, the reason is stored where the lawyer's account can read it, and the report closes as "Action taken". It also says that the app has no button to reinstate.
  - **A lawyer who is already suspended:** the server then only closes the report, and the confirmation says that instead.
- **Admin Overview (`admin_overview_screen.dart`):** the Reports tab says what the reports screen does, instead of "The reports service is not connected yet."
- **Private cases (`case_actions.dart`, `case_progress.dart`, `case_progress_repository.dart`):**
  - **Move to next stage** calls `advance_case_stage` after a confirmation that names the case and both stages, because a stage cannot be moved back. Moving to Closed also says that no more updates can be added.
  - **Quick case update** calls `post_case_update` with 1 to 4000 characters, always as not visible to a client.
  - **Shared cases are unchanged.** A case counts as shared if it has any row in `case_shares`, even a withdrawn one. A test compares the whole text of a shared card.
  - A closed private case offers no actions.
  - **Hearing date:** in Urdu, the English date on a case card stays in one piece.
- **Results, by the same rules for all four actions:**
  - **Success** shows only after the server's answer; then the list reloads.
  - **Not done:** the server refused it, or it was never sent. The typed text stays.
  - **Could not confirm:** no clear answer (a lost connection, a gateway error, or none within 15 seconds). The action stays blocked until a check has read the report or case again. An unconfirmed case update is remembered when the lawyer leaves the screen, until sign-out or an app restart.
  - **Changed by someone else:** a report that is already resolved, or a case that has moved on, says so and the list reloads.
  - A double tap sends one action, and the sheet or dialog stays open until the answer arrives. Report text, reasons and update text are never logged or put in a URL.
- **Shared code:** `server_refusal.dart` (what counts as refused; moved out of New Case's repository, same rule), `action_step.dart` (the steps of a confirmed action) and `HaqActionNotice` in `feedback_states.dart` (the message with its check button).
- **Tests (87 new; fakes only, never the real backend):** the repositories run a real `SupabaseClient` against a local fake server.
  - `supabase_report_moderation_repository_test.dart` (new, 19), `admin_reports_screen_test.dart` (25, was 12), `server_refusal_test.dart` (new, 2).
  - `supabase_case_progress_repository_test.dart` (new, 20), `case_actions_test.dart` (new, 25), `case_progress_test.dart` (new, 3).
  - `lawyer_requests_tab_test.dart` (2 new), `lawyer_cases_tab_test.dart` (2 new) and `admin_overview_screen_test.dart` (1 new).
  - **Checked by breaking the code:** 16 safeguards were removed one at a time in a copy of the project, such as the double-tap guard or the check before another try. The tests failed every time.
- **Verification:** `dart format` on the 21 changed Dart files (no changes left); `flutter analyze`: no issues found; `flutter test -j 8`: 463 passed, 1 skipped (the development pin check), 0 failed. Before each commit, a clean copy of it was analyzed (no issues) and ran its own tests (13, 96 and 115 passed). `flutter build apk --debug --dart-define-from-file=supabase.local.json`: built, before the two small fixes that were added last.
- **Phone (looking only):** the debug APK (SHA-256 `6538110884b8a03e19a9769052629d0c2041eb27222f1fbc3162620db94de51e`) was installed, and the hash on the phone matches. Screenshots: `build/logs/phone_shots/round3/`.
  - **Admin test account:** Reports & Content loads without an error: "No reports", and Recent activity shows "Approved a lawyer application".
  - **Lawyer test account:** Requests shows "No requests yet" and Cases shows "No cases yet.", both without an error.
  - **Not seen in this check:** report cards and their actions, the filter labels, and the case buttons, because the dev project had no reports, requests or cases. They were checked in widget tests and in images rendered with the app's fonts at the phone's size, in English and Urdu.
  - No crash, ANR or Flutter error since the install. The owner account is signed in again, still a citizen with its application pending.
- **Phone test with real data (owner-approved, dev project only, same APK):** 14 checks passed, none failed and 1 was blocked. Report: `build/logs/real_data_test_2026-12-23.md`.
  - **Four changes, all made through the app:** the lawyer test account's city and availability; one private case with one update and one stage move; one report against that lawyer; and its dismissal by the admin test account.
  - **Passed:** the lawyer appears in Find a lawyer; the profile and Send Request open (no request was sent); the case card shows the saved case and its new stage; the report card appears for the admin and leaves the open list after Dismiss.
  - **Blocked at first:** "the update is listed", because the app had no screen for it. It passed later the same day with the round 4 build.
  - The database was compared before and after with read-only queries, and only the expected tables changed. Suspend, Approve and Reject were not used.
  - The test case, its update and the dismissed report stay in the dev project, because the app cannot delete them.
- **Unreviewed Urdu (my translations; braces mark a value the app fills in):**
  - **New on Admin Overview, 1:** "شہریوں کی رپورٹس دیکھیں۔ آپ رپورٹ خارج کر سکتے ہیں یا وکیل کو معطل کر سکتے ہیں۔"
  - **New on Reports, 24:**
    - رپورٹ: {name}
    - رپورٹ خارج کر دی گئی۔
    - رپورٹ بند کر دی گئی۔
    - وکیل معطل کر دیا گیا اور رپورٹ بند ہو گئی۔
    - کارروائی نہیں ہوئی۔ کچھ تبدیل نہیں ہوا اور آپ کی وجہ موجود ہے۔ دوبارہ کوشش کریں۔
    - تصدیق نہیں ہو سکی۔ ممکن ہے کارروائی ہو چکی ہو۔ دوبارہ کوشش سے پہلے رپورٹ چیک کریں۔
    - اب بھی تصدیق نہیں ہو سکی۔ کنکشن دیکھیں، پھر رپورٹ دوبارہ چیک کریں۔
    - کارروائی نہیں ہوئی۔ رپورٹ ابھی کھلی ہے، اس لیے آپ دوبارہ کوشش کر سکتے ہیں۔
    - کارروائی نہیں ہوئی۔ یہ رپورٹ پہلے ہی نمٹائی جا چکی ہے یا اب دستیاب نہیں۔
    - رپورٹ چیک کریں
    - وجہ 1000 حروف کے اندر رکھیں۔
    - رپورٹس پر واپس جائیں
    - یہ رپورٹ بند کریں؟
    - {name} پہلے سے معطل ہیں، اس لیے وکیل کے لیے کچھ نہیں بدلے گا۔
    - یہ رپورٹ "کارروائی ہوئی" کے طور پر بند ہو جائے گی۔
    - رپورٹ بند کریں
    - {name} کو معطل کریں؟
    - اس وکیل نے نام نہیں دیا۔
    - • وکیل کو "وکیل تلاش کریں" کی فہرست سے ہٹا دیا جائے گا۔
    - • وکیل اپنے مقدمات نہیں کھول سکیں گے اور درخواستیں نہیں لے سکیں گے۔
    - • جن درخواستوں کا جواب نہیں دیا گیا وہ منسوخ ہو جائیں گی، اور یہ ان شہریوں کی ہسٹری میں نظر آئے گا۔
    - • آپ کی وجہ وکیل کے ریکارڈ میں محفوظ ہوگی، اور وکیل کا اکاؤنٹ اسے پڑھ سکتا ہے۔
    - • یہ رپورٹ "کارروائی ہوئی" کے طور پر بند ہو جائے گی۔
    - • صرف ایڈمن وکیل کو بحال کر سکتا ہے، اور اس ایپ میں ابھی اس کا بٹن نہیں ہے۔
  - **New on private cases, 26:**
    - یہ مقدمہ بند ہے، اس لیے مزید اپڈیٹ شامل نہیں کی جا سکتی۔
    - اگلے مرحلے میں لے جائیں: {stage}
    - مقدمہ چیک کریں
    - اب بھی تصدیق نہیں ہو سکی۔ کنکشن دیکھیں، پھر مقدمہ دوبارہ چیک کریں۔
    - مقدمات پر واپس جائیں
    - مقدمہ بند کر دیا گیا۔
    - مقدمہ "{stage}" کے مرحلے میں چلا گیا۔
    - کارروائی نہیں ہوئی۔ مرحلہ تبدیل نہیں ہوا۔ دوبارہ کوشش کریں۔
    - تصدیق نہیں ہو سکی۔ ممکن ہے مقدمہ اگلے مرحلے میں جا چکا ہو۔ دوبارہ کوشش سے پہلے مقدمہ چیک کریں۔
    - کارروائی نہیں ہوئی۔ مقدمہ ابھی "{from}" کے مرحلے پر ہے، اس لیے آپ دوبارہ کوشش کر سکتے ہیں۔
    - کارروائی نہیں ہوئی۔ فہرست لوڈ ہونے کے بعد یہ مقدمہ بدل چکا ہے۔ موجودہ مرحلہ دیکھنے کے لیے واپس جائیں۔
    - یہ مقدمہ بند کریں؟
    - اگلے مرحلے میں لے جائیں؟
    - یہ مقدمہ "{from}" سے "{to}" کے مرحلے میں چلا جائے گا۔ مرحلہ واپس نہیں کیا جا سکتا۔
    - بند کرنے سے مقدمہ مکمل شمار ہوگا اور مزید اپڈیٹ شامل نہیں کی جا سکے گی۔
    - مقدمہ بند کریں
    - منتقل کریں
    - اپڈیٹ محفوظ ہو گئی۔
    - کارروائی نہیں ہوئی۔ اپڈیٹ محفوظ نہیں ہوئی اور آپ کا متن موجود ہے۔ دوبارہ کوشش کریں۔
    - تصدیق نہیں ہو سکی۔ ممکن ہے اپڈیٹ محفوظ ہو چکی ہو۔ دوبارہ شامل کرنے سے پہلے مقدمہ چیک کریں۔
    - کارروائی نہیں ہوئی۔ اپڈیٹ محفوظ نہیں ہوئی، اس لیے آپ اسے دوبارہ شامل کر سکتے ہیں۔
    - کارروائی نہیں ہوئی۔ یہ مقدمہ اب بند ہے، اس لیے اپڈیٹ شامل نہیں ہو سکتی۔
    - یہ صرف آپ دیکھ سکتے ہیں۔ یہ مقدمہ کسی موکل کے ساتھ شیئر نہیں ہے۔
    - اپڈیٹ
    - اپڈیٹ 4000 حروف کے اندر رکھیں۔
    - اپڈیٹ شامل کریں
  - **Removed, no longer used, 5:** "رپورٹس کی سروس ابھی منسلک نہیں۔", "رپورٹس ابھی منسلک نہیں", "رپورٹس کی سروس منسلک ہونے کے بعد یہاں دکھائی دیں گی۔", "اس وکیل کو معطل کیا جائے گا۔", "کارروائی مکمل نہیں ہو سکی۔ دوبارہ کوشش کریں۔".

### 2026-12-23 Round 2: small fixes and New Case saving (committed as `f9f6e13`, `2d70742`, `89720bf`, `66a3098` and `466922a`)

- **Scope:** owner's request: Part A (the Emergency guide's Try again button, History's label, New Case's bottom tabs and the five smaller phone issues) and Part B (New Case saving through the existing `create_case`). Nothing was written to the hosted database. Full report: `build/logs/round2_2026-12-23.md`. Committed and pushed the same day after owner approval: `f9f6e13` (Emergency guide), `2d70742` (History), `89720bf` (bottom tabs), `66a3098` (the four phone fixes), `466922a` (New Case saving) and `416d89f` (this file). Push report: `build/logs/push_2026-12-23.md`.
- **Emergency guide (`emergency_guide_screen.dart`):** the contact error now has a "Try again" button (the shared `retry` string) that loads the saved contact again.
- **History (`citizen_history_screen.dart`):** the retry button uses the shared `retry` string: "Try again", and in Urdu "دوبارہ کوشش کریں", the same Urdu as before.
- **New Case bottom tabs (`lawyer_navigation.dart`, `new_case_screen.dart`):** the lawyer tab bar takes an optional question to ask before it leaves a screen; only New Case passes one. With any entry, a tab shows the same "Discard this case?" dialog as Back, and only Discard opens the tab. An empty form leaves at once, and the tabs do nothing while a save is in flight. Other screens' tabs are unchanged.
- **The five phone issues:**
  - **Keyboard after the pickers: fixed.** New Case takes focus off the text fields before the date or time picker opens, so nothing is refocused when the picker closes. The "Remind me" menu takes focus itself, so the keyboard does not come back after it either; it was not changed.
  - **"Verified Advocate" card late: fixed.** On Requests the list waits behind the progress bar until the profile behind the card has loaded or failed, so both appear together; if the profile fails, the list shows without the card. With it, the profile controller (`lawyer_profile_controller.dart`) starts loading after it has first reported "loading". Before, a failure that came at once was overwritten by that first "loading" and the progress bar never ended.
  - **Tab tap lost after reopening: not changed.** Checked on the phone; the findings are in the Fix list.
  - **Recent activity raw action names: fixed (`admin_activity_list.dart`).** The six actions the server writes read as short sentences: "Approved a lawyer application", "Rejected a lawyer application", "Suspended a lawyer", "Reinstated a lawyer", "Dismissed a report" and "Took action on a report". Any other action keeps its raw name with spaces. The list's two Urdu messages (error and empty) had been stored as unreadable text, as if decoded twice. They are restored to the text listed in the Screen 8 entry.
  - **"Overview" label smaller: fixed (`admin_overview_screen.dart`).** Each label is measured with the text style it is drawn in and laid out at the widest label's width, so on a narrow screen all four shrink by the same amount.
- **New Case saving:**
  - **Domain (`lawyer_case_draft.dart`):** the save error now says which of two things happened. `notSaved` means the server refused the case or it was never sent. `unconfirmed` means it was sent and no answer came back. The repository contract also has `isSaved`.
  - **Data (`lawyer_case_repository.dart`):** `SupabaseLawyerCaseRepository` replaces the not-connected stub. `create` calls `create_case` with the form's details as a private case: no linked request (`p_accepted_request_id` null) and not shared with a client (`p_share_with_client` false). The hearing time is sent in UTC, and empty notes are sent as null. It uses the signed-in lawyer's token, with retries off and a 15-second timeout.
    - **Not saved:** no session, or another user's session (then nothing is sent), and any database or PostgREST error code.
    - **Unconfirmed:** a gateway status, a lost connection, a timeout, or an answer that is not a case id.
    - **`isSaved`:** reads `get_my_cases` and looks for a case with every detail the same.
  - **Screen (`new_case_screen.dart`):** a save returns to Cases, which reloads and lists the new case. When a save fails, the entries stay and one of two messages shows: "The case was not saved. Your entries are kept. Try again." or "The app could not confirm that the case was saved. Your entries are kept. Check your connection and save again; the case will not be saved twice." After an unconfirmed save, the next save looks for the case first and does not create it again if it is there.
  - **Limit:** `create_case` takes no idempotency key, so the check compares details. If the lawyer already has a case with exactly the same details, a retry after an unconfirmed save counts it as this one.
- **Tests (33 new, 2 removed, 4 changed: 31 more in all; fakes only, no real backend):**
  - `supabase_lawyer_case_repository_test.dart` (new, 13): a real `SupabaseClient` against a local fake server on 127.0.0.1.
    - The exact `create_case` path, token and body, including a free case with nulls.
    - Refusal codes 22023, 42501, 28000 and PGRST202 are not saved.
    - A 502 gateway page, a dropped connection, and non-id answers are unconfirmed.
    - No matching session sends nothing.
    - `isSaved` finds an exact match (also with nulls) and rejects a difference in each of nine details. An empty list is false. A failed read cannot tell, and without a session it sends nothing.
  - `new_case_screen_test.dart` (12 new; the 2 removed are the not-connected test and the old failure test; 1 changed):
    - A refused save and an unconfirmed save each show their message and keep the entries; an unexpected error counts as unconfirmed.
    - The retry rules: found means it is not saved again, not found means it is saved, and a failed check saves nothing.
    - The keyboard after the pickers and after the "Remind me" menu.
    - In the whole app: a save lists the new case on Cases, and a failed save stays on New Case.
    - The bottom tabs: an empty form leaves at once, Keep editing stays, and Discard opens the tab.
  - `lawyer_requests_tab_test.dart` (3): the list waits for the card; a profile that fails shows the list without it; a profile source that fails at once does not hold the list.
  - `admin_overview_screen_test.dart` (4): the six labels in English and in Urdu; the Urdu empty and error messages; the four tab labels have one height on a 720 x 1650, density-2 screen, in English and Urdu.
  - `emergency_guide_screen_test.dart` (1 new, 1 changed): Try again loads the contact once more.
  - `citizen_history_screen_test.dart` (1 changed): the button reads "Try again".
  - `lawyer_profile_test.dart` (1 changed): "late profile load is discarded after an account switch" holds the profile load. The Requests landing now shows its progress bar during the load, so the test pumps to the landing instead of waiting for it to settle.
  - **Checked against the old code:** with each fix undone in turn, its new tests failed: the keyboard, the bottom tabs, the label heights, the list wait, and the profile failure that comes at once.
- **Verification:** `dart format` on the changed Dart files; `flutter analyze`: no issues found; `flutter test -j 8`: 376 passed, 1 skipped (the development pin check), 0 failed; `flutter build apk --debug --dart-define-from-file=supabase.local.json`: built. The report lists each command and outcome.
- **Phone:** the debug APK (SHA-256 `28e95ddf9bc49649fe28b980be6ed79ae114fbfd6bdf7d6642400498ddb8607d`) was installed and its hash checked on the phone. Nothing was saved, approved or rejected. Screenshots: `build/logs/phone_shots/round2/`.
  - **Confirmed:**
    - The bottom tabs ask first: Keep editing stays, and Discard opens the tab.
    - The keyboard stays closed after the date picker, the time picker and the "Remind me" menu.
    - On a cold start, the "Verified Advocate" card and the list appear together.
    - The four Admin tab labels have one height: 17 px each, against 18 to 21 px before.
    - Recent activity reads "Approved a lawyer application".
    - New Case opens from Cases, and Back and Cancel return there.
  - **Not shown:** the Emergency Guide and History errors, because both loaded without one. The widget tests cover them.
  - **Tab tap lost: still happens, not changed.** See the Fix list.
  - **Logs:** no crash, ANR or Flutter error since the install. One older crash, from before this round, is in "Check (still open)".
  - **Accounts:** the owner account, then the lawyer test account, then the admin test account, all signed in by their place in Google's account chooser. The owner account was signed in again at the end and is left as a citizen with its application pending.
- **Unreviewed Urdu (my translations):**
  - **New, 8:**
    - The activity labels: "وکیل کی ایک درخواست منظور کی", "وکیل کی ایک درخواست مسترد کی", "ایک وکیل کو معطل کیا", "ایک وکیل کو بحال کیا", "ایک رپورٹ خارج کی" and "ایک رپورٹ پر کارروائی کی".
    - The save messages: "مقدمہ محفوظ نہیں ہوا۔ آپ کی معلومات اسی اسکرین پر موجود ہیں۔ دوبارہ کوشش کریں۔" and "ایپ تصدیق نہیں کر سکی کہ مقدمہ محفوظ ہوا۔ آپ کی معلومات اسی اسکرین پر موجود ہیں۔ کنکشن چیک کر کے دوبارہ محفوظ کریں؛ مقدمہ دو بار محفوظ نہیں ہوگا۔".
  - **Restored, already listed:** "سرگرمی لوڈ نہیں ہو سکی۔ دوبارہ کوشش کریں۔" and "ابھی کوئی سرگرمی نہیں۔".
  - **Removed, no longer used:** "مقدمہ محفوظ کرنا ابھی منسلک نہیں ہے۔ آپ کا فارم محفوظ ہے۔" and "مقدمہ محفوظ نہیں ہو سکا۔ دوبارہ کوشش کریں۔".

### 2026-12-22 Routing fixes: sign-in landing, rechecks and Profile from History (committed as `50be00b`)

- **Status:** Built after the reinstall device check; committed as `50be00b` after owner approval. Owner decisions: start with the routing fixes; open Profile from the History tab.
- **Sign-in landing (device check failure 1):** while the account loads, the app now waits on the start screen (`/`) instead of `/account`. A fresh sign-in therefore opens the role landing (Citizen: Find a lawyer) instead of staying on the Account holding page. Account still shows a failed account check (error, Try again, Sign out) and restricted or unresolved accounts.
- **Rechecks keep the screen:** returning to the app, and a change in the same session (a registration choice used or expired), now recheck the account without the loading state. The user stays on the current screen; the router moves them only if the new status no longer allows it. Try again on the lawyer application and on Profile, and the refresh after an application submit, work the same way, so the application then shows its pending status. `retry()` (Account Try again, consent) still reloads from the start.
- **Registration choice:** after "Confirm and continue", a citizen-role account that chose Lawyer opens the lawyer application. Any other choice, and "Discard choice", opens the home screen the router picks. No role, application or hosted data is changed.
- **Profile from History (device check failure 2):** History & Case now uses the same top bar, heading row and bottom navigation as the other citizen tabs, with the History tab selected. A green "My Profile" link (48 dp target) sits at the end of the heading row, where design frame 10 shows the user's name, and opens Profile & Settings. Profile & Settings now shows the History tab as selected (design frame 16). Sign out, theme and language are reached there. No new Urdu text: the link uses the existing `myProfile` label ("میرا پروفائل"), which is unreviewed.
- **Back buttons:** the lawyer application's Back opens the home screen (was `/account`); admin review's Back opens Admin Overview (was `/account`), the same as Reports.
- **Account page (device check failure 3):** no screen links to `/account` any more and a ready account is never sent there, so ready citizens no longer see "Your workspace is not available yet". The route stays for restricted and unresolved accounts and for the test helper. A ready account already on it (for example when a registration choice expires while open) is not moved.
- **Shared widget:** `EntryScreenHeader` takes an optional trailing `action`; only History uses it.
- **Tests:** new `test/features/profile/history_profile_link_test.dart` (History to Profile, tab selection, Back, 48 dp, narrow Urdu RTL). Loading cases in `landing_redirect_test.dart`; same-session recheck and refresh versus retry in `account_resolution_controller_test.dart`; fresh sign-in, citizen choice and lawyer choice routes in `entry_flow_test.dart`; resume keeps the screen in `widget_test.dart`; the loading expectation in `citizen_profile_controller_test.dart`.
- **New Case test fix (owner request):** `test/features/cases/new_case_screen_test.dart` failed after midday. The time picker starts at the current time, so the entered 10:00 kept PM and saved 22:00 ("saving shows progress while the write is in flight"). `pickTime` now also selects AM, so the test saves 10:00 at any time of day; the date is the 15th of next month, so that time is always in the future. Test only; the New Case screen is unchanged. That file: 10 passed.
- **Renders:** `build/design_audit/widget_check/routing_fix/` (History and Profile, English and Urdu, light and dark, synthetic fakes).
- **Verification:** `dart format` on the 17 changed Dart files (0 changed); `flutter analyze` No issues found; `flutter test -j 8`: 294 passed, 1 skipped, 0 failed.
- **Not changed (follow-ups):** a token refresh (about hourly) still reloads the account and sends the user through the start screen to the landing; a failed recheck while offline still opens the Account error page; History content (frame 10 cards, English text inside Urdu paragraphs, tight Urdu section headings, the extra Lawyers button) is for its own design pass; how a signed-in citizen reaches the lawyer application other than through a lawyer sign-up is undecided.
- **Phone:** debug APK built with `--dart-define-from-file=supabase.local.json` and installed with `adb install -r`, which keeps the app's data. Launched with monkey; 30 s later the signed-in citizen account showed Find a lawyer with the Lawyers tab selected, not the Account page (`build/design_audit/device_check/routing_fix/00_launch.png`). That was a cold start with the saved session, not a fresh sign-in.
- **Not verified on the phone:** no taps were made, so a fresh sign-in, the History to Profile link, Back, Urdu and dark mode are covered only by widget tests and renders.

### 2026-12-22 Signed-in landing: home screen by role

- **Status:** Owner approved. A ready, consented, unrestricted account now lands on its own home screen instead of the Account holding page: Citizen to Find a lawyer (`/citizen/lawyers`), verified lawyer to Requests (`/lawyer/requests`), admin to Admin Overview (`/admin/overview`). Each landing applies only when the account passes the same owner gate as the target screen.
- **Holding page kept:** restricted accounts (inactive; pending, rejected or suspended lawyer), accounts that fail the owner gate, and accounts with an unresolved registration attempt still see the Account holding page. Any attempt still present (including an expired one or one bound to another user) keeps the existing owner gates closed, so Account remains where it is resolved. Consent is still required first. Correction: this note said `/account` stays reachable from the Account link, but no citizen screen linked to it; see the routing fixes entry above.
- **No role state:** the server always returns a role and new sign-ups default to Citizen, so "no role yet" is handled as a pending registration choice on the Account screen. The holding message still appears above that choice; the Account screen was not changed.
- **Effect:** the Citizen directory landing reads the citizen profile once for its home-city pill. Read only. No role, consent or hosted data changed.
- **Tests:** new `test/app/router/landing_redirect_test.dart` (landing rules) and `test/support/account_home.dart` (opens `/account` through the router; landing fakes). Whole-app tests that drove the holding page now open it first; admin denial tests now check the Admin Overview location. The resume test uses Flutter's full lifecycle order.
- **Not verified:** widget and unit tests only. Not checked on the phone.

### 2026-12-22 Screen 16 Lawyer Portfolio: presentation change (commit 7a8521e)

- **Status:** Committed in `7a8521e` after owner approval. Four changes only: (1) the branded top bar and the "Advocate Profile" heading row, the same pattern as Screen 15; (2) the Sign out button is removed from the portfolio page, Back is kept; (3) the consultation fee is shown as whole rupees with an "Rs." prefix in English (for example 125050 paisa shows as Rs. 1,251; the value is rounded to the nearest rupee and the stored value is unchanged); (4) the English title changes from "Advocate profile" to "Advocate Profile". The Verified badge, the "Send Request" and "Report Lawyer" labels and the data read are unchanged. "120+ cases" and "1.2 km" from the design are not shown.
- **Urdu labels, unreviewed:** no new Urdu text was added. The existing Urdu title ("وکیل کا پروفائل") and fee format ("{amount} روپے") were not reviewed and are not verified.
- **Renders:** `build/design_audit/widget_check/screen_16/` (English and Urdu, light and dark, synthetic fakes).
- **Not verified:** widget renders only, not verified on the phone. The Urdu renders were not viewed in detail.
- **Verification:** `dart format` on the changed file; `flutter analyze` No issues found; `flutter test` 274 passed, 1 skipped, on a clean index export before the commit.

### 2026-12-22 Screen 15 Consent: presentation change (branded header)

- **Status:** Presentation change only. The consent screen now uses the branded top bar and the "Privacy & Safety" heading row, the same pattern as the other entry screens. No pill and no design summary cards. The six approved paragraphs, the `privacy-safety-v1` version, the Accept and continue button, the Decline path and the accept write are unchanged.
- **Renders:** `build/design_audit/widget_check/screen_15/` (English and Urdu, light and dark, synthetic fakes).
- **Not verified:** the back arrow on this gate screen is the existing `EntryPage` default. Not checked on the device.

### 2026-12-22 Screens 12 to 14 Empty, Offline and Location Off: built and committed as `a150993`

- **Status:** Built and tested. Committed as `a150993`. Not captured on the phone. No hosted writes.
- **Screen 12, lawyer Requests with no requests** (`lib/features/lawyer_profile/presentation/lawyer_work_screen.dart`): when the lawyer has no requests at all, the list shows `HaqEmptyState` with the design copy and a read-only "Complete my profile" checklist. Each row opens the profile. Filtered empty lists keep their existing text. No availability toggle. Identity card and Sign out are kept.
- **Screen 13, Ask Rights offline** (`lib/features/rights/presentation/ask_rights_screen.dart`): when the device is offline, the screen shows `HaqOfflineBanner` and two capability rows: Rights and the bundled Emergency steps work offline; the saved emergency contact needs a connection. When online, a "Find a lawyer" button opens the directory. No sync note, no "Stored" chip, no "Fresh AI explanations", no "Articles 8 to 28".
- **Screen 14, Find a lawyer with location off** (`lib/features/discovery/presentation/lawyer_directory_screen.dart`): `HaqLocationOffCard` is shown with "Continue with city", which filters the directory by the profile city. The header pill is the profile city, or "No city set" when empty. "Turn on location" stays disabled with the existing "not connected" note. No distance sorting and no fixed city chips.
- **Copy changed in `lib/app/widgets/feedback_states.dart`:** the offline banner no longer says Rights and the Emergency guide "still work" without qualification, and the location card no longer promises sorting by distance. Both are needed for the owner's decisions 8 and 12. The Urdu for both was reworded and is unreviewed.
- **Unreviewed Urdu (my translations):** "وکیل تلاش کریں"; "حقوق اور بنڈل شدہ ایمرجنسی اقدامات آف لائن کام کرتے ہیں۔"; "محفوظ ایمرجنسی رابطہ نمبر کے لیے انٹرنیٹ چاہیے۔"; "ابھی کوئی درخواست نہیں"; "جب کوئی شہری آپ کو درخواست بھیجے گا تو وہ یہاں دکھائی دے گی۔ درخواستیں وصول کرنے کے لیے اپنی دستیابی آن رکھیں۔"; "میری پروفائل مکمل کریں"; "دفتر کا مقام اور اوقات شامل کریں"; "مشق کے شعبے اور زبانیں شامل کریں"; "اگر آپ مفت مقدمات لیتے ہیں تو اسے آن کریں"; "شہر منتخب نہیں"; the reworded location-card and offline-banner sentences.
- **Not shown:** "Get more requests" (no source). The lawyer identity card is not in the render because it needs a lawyer profile fake.
- **Tests:** `test/features/rights/ask_rights_offline_state_test.dart`, `test/features/lawyer_profile/lawyer_requests_empty_test.dart`, `test/features/discovery/lawyer_directory_location_test.dart` (new). `test/features/discovery/lawyer_directory_widget_test.dart`: the reveal helper now returns to the top when a target is not built, and one assertion reveals its text first. Both changes are needed because the location card makes the directory scrollable.
- **Renders:** `build/design_audit/widget_check/screen_12_14/` (12 PNG, English and Urdu, light and dark, synthetic fakes).

### 2026-12-22 Screen 8 Admin Overview: built and committed as `5e2ad35`

- **Status:** Built and tested. Committed as `5e2ad35`, "Screen 8: Admin Overview", with `lib/features/admin/presentation/admin_overview_screen.dart`, `lib/features/admin/domain/admin_activity.dart`, `lib/features/admin/data/supabase_admin_activity_repository.dart`, `test/features/admin/admin_overview_screen_test.dart`, `test/features/admin/admin_activity_test.dart` and this entry. The admin reports screen and its moderation files are not part of this slice.
- **Routes:** the `/admin/overview` route was committed as `5b1224b`, and the Account link to it as `26a44c0`.
- **Unreviewed Urdu:** the Account button label "ایڈمن اوورویو" (Admin Overview) is my translation. It needs review.
- **Changes:** branded top bar with the "Admin Console" heading; the "Super Admin" label is dropped. The Licenses tab name is kept. "Lawyers pending" comes from the existing review list (`admin_get_lawyer_applications` with `pending`). "Open reports" and the design's other figures (verified lawyers, verified lawyers by city, questions asked, questions this week, requests by status, most searched articles) show "Not connected yet". "Cases this month" is removed. A read-only "Recent activity" list comes from `admin_get_audit_events` (newest 10 rows); an empty result shows "No recent activity.", a failure shows an error line, and no rows are invented. The Reports tab stays "Not connected yet"; no reads or resolve or suspend actions are wired.
- **Lawyer count:** `admin_get_lawyer_applications` accepts `pending`, `verified`, `rejected`, `suspended` and `all`. No verified count is shown yet.
- **Unreviewed Urdu:** new labels are my translations ("ایڈمن کنسول", "تصدیق شدہ وکلا", "شہر کے لحاظ سے تصدیق شدہ وکلا", "پوچھے گئے سوالات", "اس ہفتے کے سوالات", "درخواستیں بذریعہ حیثیت", "سب سے زیادہ تلاش شدہ آرٹیکل", "حالیہ سرگرمی", "ابھی کوئی سرگرمی نہیں۔", "سرگرمی لوڈ نہیں ہو سکی۔ دوبارہ کوشش کریں۔"). Existing Urdu labels are unchanged.
- **Verification:** `dart format` on the changed files; `flutter analyze` 0 errors, 0 warnings, 13 info lints (none in admin files); `flutter test` 248 passed, 1 skipped (pre-existing), 0 failed. Overview test file: 10 tests. Parser test file: 6 tests.
- **Widget renders:** `build/design_audit/widget_check/screen_08/` (English and Urdu, light and dark: 4 PNGs), synthetic fakes only. Not captured on the phone.
- **Layout fixes:** segment labels no longer break mid-word (labels shrink to fit on one line; the selected-check icon is off on the Screen 6 segments). The two top KPI cards on Screen 8 share one height. Re-rendered and checked in English and Urdu, light and dark.
- **Test count:** 239 before, 248 now: +3 on the overview test file (7 tests before, 10 now: 3 added, 5 renamed or replaced, 2 kept) and +6 new parser tests in `admin_activity_test.dart`.
- **Not shown, no data:** the design's KPI figures (18, 4, 1, 142), city counts, article counts, request-status counts and question totals. The design's sample figures are not used.

### 2026-12-22 Screen 7 New Case: built and committed as `ae18626`

- **Status:** Built and tested. Committed as `ae18626`, "Screen 7: New Case", with `lib/features/cases/domain/lawyer_case_draft.dart`, `lib/features/cases/data/lawyer_case_repository.dart`, `lib/features/cases/presentation/new_case_screen.dart`, `test/features/cases/new_case_screen_test.dart` and this entry. Its route was committed as `840c823`.
- **Changes:** branded top bar with a "New Case" heading row and the "Lawyer" pill. New fields: case title (1–200), court / place (1–160), hearing time (date and time are combined into one `hearing_at` value), reminder (None or 1 day before, stored as 1440 minutes), payment (Unpaid or Free only; Paid is set later with Mark Paid), and fee in whole rupees (stored as paisa, ×100). An unpaid case needs a fee above zero; a free case hides the fee and saves zero. The stage dropdown is removed. "Notify client" is a disabled switch marked "Not connected yet"; the voice note row is marked "Not connected yet"; the share footnote is kept but hidden while notify is off. Cancel and the inline error panel are kept.
- **Save:** still a stub. It shows "Saving cases is not connected yet" and keeps the entries. `create_case` is not called.
- **Unreviewed Urdu:** the new labels and messages (title, court, time, reminder, payment, fee, the "Lawyer" pill, the not-connected rows and the hidden footnote) are my translations. Existing Urdu labels are unchanged.
- **Verification:** `dart format` on the three changed files; `flutter analyze` 0 errors, 0 warnings, 13 info lints (none in these files); `flutter test` 239 passed, 1 skipped (pre-existing), 0 failed. The New Case test file has 10 tests.
- **Widget renders:** `build/design_audit/widget_check/screen_07/` (English and Urdu, light and dark: 4 PNGs), empty form only, no saves. Not captured on the phone.
- **Not shown, no data:** client name from an accepted request, the notify-client picker, the voice note, and reminder delivery (no delivery code found).

### 2026-12-22 Screen 6 Lawyer Requests and Cases: built and committed as `1d40feb`

- **Status:** Built and checked. Committed as `1d40feb`, "Screen 6: Lawyer Requests and Cases", with `lib/features/lawyer_profile/presentation/lawyer_work_screen.dart`, `lib/features/lawyer_profile/data/lawyer_work_repository.dart` and this entry. The segment label fix followed as `96012ec`.
- **Requests:** branded top bar and "Requests" heading row; read-only identity card from the existing profile ("Verified Advocate", practice areas, city; availability toggles left out, not connected); New / Accepted / Declined segments with real counts; footer summary from the same counts; request cards show purpose, status, time from `created_at`, the situation text as the body, and matched articles from `request_articles` (one read for all requests); Accept and Decline as before; the "Open a request" note with "Not connected yet". The request detail screen is not built.
- **Cases:** branded top bar and "Cases" heading row; the bottom navigation is shown; case cards show title, client, court and hearing date (only the fields the current `get_my_cases` query returns, mapped in the repository; the query is unchanged); stage label with "n of 6"; progress is the stage position, labelled as stage-based; shared-case note kept. Move to next stage, quick update, voice note, fee and payment, reminder, and upcoming hearings are marked "Not connected yet".
- **Sign out:** kept on both screens. The lawyer My Profile screen has no Sign out button, so removing it here would leave no sign-out path for lawyers. Remove it once My Profile has one.
- **Unreviewed Urdu:** new labels are my translations (for example "نیا", "قبول شدہ", "مسترد", "مرحلہ", "آنے والی سماعتیں", "موکل کے ساتھ شیئر ہے").
- **Verification:** `dart format` on the two changed files (1 reformatted, then 0 changed); `flutter analyze` 0 errors, 0 warnings, 13 info lints (none in these files); `flutter test` 235 passed, 1 skipped (pre-existing), 0 failed. No new tests were added for this screen; the repository and screen behaviours are covered by the capture renders only.
- **Widget renders:** `build/design_audit/widget_check/screen_06/` (English and Urdu, light and dark: 8 PNGs), synthetic items only. Not captured on the phone; the device account is a citizen account.
- **Not shown, no data:** the design's client name on requests, the availability and pro bono toggles, the voice note, fee, reminder, upcoming hearing dates, and the "Visible to client" update list.

### 2026-12-22 Screen 5 Earnings: built and committed as `4e45432`

- **Status:** Built and tested. Committed as `4e45432`, "Screen 5: Earnings", with `lib/features/earnings/` (all files), `lib/app/widgets/lawyer_navigation.dart`, the Earnings route hunk of `app_router.dart` only, the Earnings wiring in `lawyer_profile_screen.dart`, the Earnings tests and this entry.
- **Changes:** branded top bar with an "Earnings" heading row and no back arrow; period label "This month" kept; a done / pending / free bar (completed includes free cases, so the segments add up to the total); pending count derived from the real entries (`EarningsSummary.pendingCases`); the free tile reads "1 case" in the singular; pending and paid lists with Mark Paid and the disclaimer "HaqSathi does not process payments." are kept as approved. Money-by-month and practice-area charts are left out, as approved.
- **Mark Paid:** not tested on the phone, as instructed. The repository is not connected, so Mark Paid only runs against a fake in tests.
- **Unreviewed Urdu:** "مکمل", "باقی", "مفت" (bar labels) are my translations.
- **Verification:** `dart format` on the changed files; `flutter analyze` 0 errors, 0 warnings, 17 pre-existing info lints; `flutter test` 235 passed, 1 skipped (pre-existing), 0 failed. Earnings test file: 8 passed (adds bar counts and the header check).
- **Clean HEAD check:** HEAD plus this file set, exported to a clean folder: `flutter analyze` 0 errors, 0 warnings, 5 pre-existing info lints (none in this set); Earnings tests 8 passed.
- **Widget renders:** `build/design_audit/widget_check/screen_05/` (English and Urdu, light and dark), synthetic fees only. Not captured on the phone.
- **Not shown, no data:** the design's money-by-month chart and cases-by-practice-area list (the fee model has no dates or practice areas). The design's sample figures are not used.

### 2026-12-22 Screen 4 Lawyer Profile: built and committed as `39efc00`

- **Status:** Built and tested. Committed as `39efc00`, "Screen 4: Lawyer Profile", with the Screen 4 files, the test file and this entry.
- **Read-only view (design):** branded top bar with a "Profile" heading row. The "License Verified" pill shows only when the account's lawyer status is verified. Identity card with the "Available" or "Not available" badge and the "Pro Bono" badge. Two metrics: experience, and consultation fee shown as "Rs 1,500" in green. The cases metric is removed (no data). "Chamber & Office Hours" always shows, with "Not set" for an empty address or hours. "Courts & Practice Areas" and "Case highlights" show when they have data; case highlights are split into bullets by line. "Edit profile" opens the editor. The Back button is removed (tab root).
- **Edit form (behind "Edit profile"):** all existing fields, the availability and free-case switches, practice-area chips, "Reload profile" (only when a save is unconfirmed), "Save profile changes", "Share office location" with its confirmation dialog, and "Stop sharing office pin". Phone and emergency contact appear only here.
- **My reading of the approved decisions:** the design shows "Save Profile Changes" in the read-only view. I kept it only in the editor, because saving with no edits makes no sense in the read-only view. Please confirm.
- **Not shown, no data:** the design's "160+ Cases" metric.
- **Unreviewed Urdu:** "درج نہیں" ("Not set") and the new section titles are my translations.
- **Verification:** `dart format` on the three changed files (0 changed); `flutter analyze` 0 errors, 0 warnings, 17 pre-existing info lints; `flutter test` 234 passed, 1 skipped (pre-existing), 0 failed. The lawyer profile test file passes 15 tests. Updated tests open the editor before the share and pin actions; a verified-owner test now expects "Rs 100" (the fixture fee). New tests cover the read-only view (design fields, no editor controls, no Back) and case-highlight bullets.
- **Not covered by a test:** the hidden "License Verified" pill for an unapproved status. An unapproved lawyer does not reach My Profile in the test harness, so this path is code-only.
- **Captures:** the phone capture was not taken. The phone's account is a citizen account, and a lawyer profile needs a verified lawyer account. Changing the account role is a hosted change that needs your permission. Widget captures with a synthetic fixture (not hosted data) are in `build/design_audit/widget_check/screen_04/` (English and Urdu, light and dark).
- **Not verified:** the edit form on the device; any save (off, as you instructed); the hidden pill for an unapproved status.

### 2026-12-22 Screen 3 Find a lawyer: done (owner approved)

- **Status:** Done. Owner approved. Committed as `88bbac4` ("Screen 3: Find a lawyer") and `dcd95e5` ("Move Sign out out of Find a lawyer").
- **Changes:** branded top bar (HaqSathi wordmark and EN/اردو pill) and a bordered "Find a lawyer" heading row. The Back arrow is hidden on this screen through a new optional `EntryPage.showBackButton` parameter (default true, so no other screen changes; only this screen passes false). The "Apply" button is removed: search runs as you type after a 400 ms pause and on the keyboard search key. The city pill shows the citizen's profile city only, and is hidden when the profile has no city (no default). Backend category chips are kept. One list of lawyers, with no Nearby/Top split, no ratings and no distance. The intro note reads "No emergency? You can still talk to a lawyer about any legal question." (the Urdu wording is my translation and is unreviewed). "Back" and "Sign out" are removed from this screen. Sign out already exists in My Profile, so no control was added there.
- **Difference from the design, kept on purpose:** the design's six icon tiles (Property, Criminal, Family, Labour, Rights, Tax) are not used. The app shows the backend's category chips, because the category list comes from the server. The design's ratings, distances, fixed sample fees and "Peshawar" pill are not shown, because the data does not exist. The filter sheet keeps its existing controls (city, maximum fee, category, experience, language, free cases); the design's saved filters and "Available now" are still not implemented.
- **Verification:** `dart format` on the changed files (0 changed after formatting); `flutter analyze` 0 errors, 0 warnings, 17 pre-existing info lints; `flutter test` 232 passed, 1 skipped (pre-existing), 0 failed. The directory widget file has 17 tests, including new ones for search as you type, the search key, no Search/Back/Sign out controls, and the city pill shown and hidden.
- **Device captures:** `build/design_audit/device_check/screen_03/` with `en_dark.png`, `en_light.png`, `ur_light.png`, `ur_dark.png`, taken on the phone (720x1650, debug banner off). The account's profile has no city, so the pill is hidden, which is correct. The directory returns no lawyers for this account, so the empty state is shown. Populated lawyer cards are not verified on the phone.
- **Not verified:** populated directory results on the phone; the city pill with a saved city; Urdu copy review. The phone was switched back to English after the captures.

### 2026-12-22 Screen 2 Emergency Guide: done (owner approved)

- **Status:** Done. Owner approved Screen 2 after review. The commit message is "Screen 2: Emergency Guide".
- **Red SMS button: verified by widget test only**, since this account has no emergency contact. The phone screenshots show the empty-contact state.
- **Location link:** the "Location link not included" row with its not-connected note is kept, as the owner decided.

- **Changes:** steps shown once as plain bullets from the design ("Immediate Steps (Stay Calm)"); the "What to do now" checkboxes removed; "Keep a record" kept as its own card; "Stay calm" intro removed and its Urdu-review note moved into the draft banner (`HaqDraftBanner` gained an optional `note`, Ask Rights unchanged); family SMS button red (`HaqPalette.urgentRed`) with the label "Open Pre-Filled SMS"; no GPS line added; "Legal aid helplines" kept with the not-yet-verified note.
- **Not in the design, kept on purpose:** the "Location link not included" row with its not-connected note, which was already present.
- **Verification:** `dart format` on the three changed files; `flutter analyze` 0 errors, 0 warnings, 17 pre-existing info lints; `flutter test` 229 passed, 0 failed (widget tests cover the single steps list, the draft note, no checkboxes, and the red SMS button colour).
- **Device captures:** `build/design_audit/device_check/screen_02/` with `en_light.png`, `ur_light.png`, `ur_dark.png`, `en_dark.png`, taken on the phone (debug banner off).
- **Limitation:** the red SMS button is not visible on the phone. It appears only with a saved emergency contact, and this account has none. Saving one would write to the hosted profile, which needs owner permission. The colour is covered by the widget test only.
- **Urdu:** the steps stay in English inside the Urdu locale until they are reviewed. The new Urdu labels ("فوری اقدامات (پرسکون رہیں)", "ریکارڈ رکھیں", "اردو مراحل قانونی جائزے کے بعد دستیاب ہوں گے۔") are unreviewed.

### 2026-12-22 Screen 1 Ask Rights: done (owner approved)

- **Status:** Done. Owner approved Screen 1 (Ask Rights) after review of the device screenshots. Committed as `08144d3` ("Screen 1: Ask Rights").
- **Screenshot folder:** `build/design_audit/device_check/` (local, gitignored). Contains `02_rights_ur_dark.png`, `02_rights_ur_light.png`, `03_emergency_ur_dark.png` (incidental, Emergency Guide in Urdu dark), `04_rights_empty.png`, `05_rights_scrolled.png`. Widget captures: `build/design_audit/header_variants/after/`.
- **Offline pill:** verified by widget test only (`test/features/rights/ask_rights_offline_pill_test.dart`, three cases: online hidden, offline English, offline Urdu). It is not verified on a real offline device: the phone was online, and Wi-Fi could not be disabled because the wireless adb link uses it.
- **Header:** HaqSathi wordmark and EN/اردو pill on the top bar; bordered "Ask Rights" heading row with the Offline pill when offline.
- **Verification:** `flutter analyze` 0 errors, 0 warnings, 17 pre-existing info lints. `flutter test` 230 passed. The Screen 1 file set also passed its 10 Ask Rights tests on a clean export of the pre-commit HEAD.
- **Known open items, carried forward:** the draft JSON (`assets/content/articles_draft_UNREVIEWED.json`) is now committed as an asset and is bundled in every build, which conflicts with AGENTS.md's no-bundling rule for unapproved legal content. It must be removed or flavor-gated before any release. Urdu copy for the new labels ("آف لائن", "SOS موڈ", "گرفتاری گائیڈ") is unreviewed. Request Sent does not show the lawyer name.

## Section-by-section completion plan

The approved HTML frames are the visual source. Each section requires relevant automated tests, Flutter analysis and a safe device review when available before moving on. Backend or legal gates remain explicit.

| Section and screens | Requirements and dependencies | Acceptance checks | Current status |
| --- | --- | --- | --- |
| 1. Profile settings and question history — 16 | FR-3, 5, 35; existing Citizen/consent gate, local preferences, question-history RLS. Delete questions only. | Persistence and storage-failure fallback; confirmation, owner scoping, failure and empty outcomes; bilingual RTL, dark, sizing and isolated device review. | Complete for local development: 34 profile tests, clean analyzer, loopback owner-filter test, isolated phone review and restart passed. Hosted deletion, real multi-account Data API and production release remain unverified. |
| 2. Citizen profile and activity — 16, 10 | FR-3, 10, 35; private contacts and authorized activity contracts. | Save/retry and private-field isolation; no fabricated activity; device and multi-account checks. | Profile implemented; activity and live cross-account verification open. |
| 3. Lawyer profile and availability — 06 | FR-4, 26, 33; verified-lawyer RLS, permitted profile fields and explicit pin sharing. | Authorized edits, suspension gates, no unsupported metrics, localized device review. | **In progress.** Prior evidence includes 29 passing profile/account/router tests, analysis, debug build and offline English, Urdu/RTL, light, dark and larger-text review. Genuine GPS acquisition (18.6 seconds) and cancellation at Urdu confirmation passed on API 36. API 29 and earlier, live owner reads/saves and cross-account authorization remain blocked. |
| 4. Lawyer discovery and portfolio — 09, 14, 15, 17, 21, 23, 24 | FR-15, 30–33, 36; existing public directory. Fee-slider and distance/ranking rules need owner decisions; GPS remains local. | Filters before pagination, empty/loading/error, portfolio and RTL/dark; populated Data API and phone checks. | Implemented in part; populated live matching and rules blocked. |
| 5. Consultation and reports — 03, 10, 18, 20, 25 | FR-16–19, 34; request/decision RPCs, explicit contact consent and withdrawal discoverability. | Idempotency, actor authorization, notifications, contact privacy and account isolation. | Not complete; withdrawal discoverability gate open. |
| 6. Cases and earnings — 04, 05, 10, 19 | FR-20–25; private data, case sharing/withdrawal contracts, local reminder and earnings aggregate decisions. | Independent explicit sharing, private field isolation, six stages, frozen history, reminders and PKR aggregates. | Not complete; sharing lifecycle and aggregation contract gates open. |
| 7. Rights, history and emergency — 07, 08, 10, 22 | FR-6–14, 36; qualified review of legal text/summaries, verified helplines and offline history rules. | Exact sourced text, reviewed bilingual content, safe offline and emergency behavior; no invented legal advice. | Blocked in part on legal and source review. |
| 8. Administration — 11, 12, 13 | FR-27–29, 37–40; role-guarded review/moderation/audit contracts and reviewer-approved content. | Permission denial, audit, accurate queue/details and bilingual device review; live multi-account checks. | Review queue implemented; remaining screens and live checks open. |
| 9. Authentication and shared states — 01, 02, 21–25 | FR-1–2, 36; OAuth configuration and reviewed Urdu consent. Phone OTP deferred. | Session restoration, consent, accessibility, provider and failure states; independently scoped live tests. | Google device path observed; Facebook, duplicate live attempts and release consent unverified. |

Section 1 verification update: `flutter test --no-pub test/features/profile` passed 33 tests. The new fake-backed tests cover preference restoration across provider-container recreation, read/write storage failure fallback, cancellation, confirmation, fake-repository owner changes and empty/error/success messages. These tests do not validate the actual PostgREST owner filter or persistence across an Android process restart. `flutter analyze --no-pub` passed with no issues after correcting a deprecated text-scaling access. The phone was connected; the existing synthetic review app targets other screens, so the new settings and deletion dialog were not reviewed on the device. No hosted history was deleted. Section 1 remains in progress and no later section has been started.

Latest section 1 verification supersedes the pending checks in the preceding paragraph. A loopback HTTP test observed the SDK send DELETE only to `question_history` with the synthetic signed-in Citizen filter and synthetic bearer session; a different requested owner was rejected before a request. This does not verify hosted RLS or a real Data API session. `flutter test --no-pub test/features/profile` passed 34 tests and `flutter analyze --no-pub` reported no issues. A separately installed `com.huzaifawaheed.haqsathi.settingsreview` debug app used fake repositories and synthetic profile data, with no Internet or location permission. On Android the English screen, Urdu RTL, dark mode and large text were observed; Urdu, dark and large remained selected after force-stop/restart. The confirmation and synthetic success, empty and failure outcomes were observed; empty and failure both displayed the unconfirmed message. The first isolated build encountered the Kotlin incremental-cache error; disabling incremental Kotlin compilation in the ignored review project allowed the build to pass. No development app data or hosted records were changed. The owner asked to stop after this section; no other section was started.

Owner accepted section 1 for continued development; hosted deletion and real multi-account verification are still not claimed. Section 2's activity/history depends on unfinished consultation and case-sharing flows and their privacy-discoverability gates. Section 3's Screen 06 and owner profile grants exist, but a complete section also requires explicit office-pin handling and full verified-lawyer workflow; it remains unimplemented pending completion rather than being marked done on a partial screen.

Section 3 started: reviewed Screen 06, owner profile grants, private contact RPC, read-only credential RPC and explicit office-pin RPC. Added an unused route-owner gate plus an owner-session-bound partial profile/verified-credential read adapter; neither is connected to navigation or a screen. Profile/contact edits, availability, language and practice details, location acquisition and explicit pin consent remain to implement. No tests, analyzer or device checks were run for this incomplete section; no backend records or migrations changed. Hosted question-history deletion, live cross-account verification and consultation/case-sharing privacy gaps remain open.

Section 3 subsequent work: expanded the still-unconnected adapter with owner-filtered profile updates, private contact read/write, and explicit office-pin share/withdraw RPC calls. The contact RPC replaces both numbers; the future controller must preserve the separately returned emergency number when changing the phone. The pin method requires finite in-range coordinates when sharing. The caller must still provide a deliberate sharing decision and device-location acquisition; no location integration, screen, navigation or controller is present. Language, practice areas and other profile fields remain unfinished. This adapter has not been tested or analyzed. No hosted writes were performed.

Latest section 3 work supersedes the unconnected status above: added a verified-lawyer-only route, account entry, initial localized profile form and controller with guarded loading, save states, availability/pro-bono controls, owner-bound profile/contact writes and confirmed pin withdrawal. When only one contact is edited, the controller reloads the pair and submits the latest other value; the existing two-argument RPC has no compare-and-swap, so concurrent contact edits may still race. The app has no device-location provider yet; sharing a new pin is unavailable even though the backend RPC exists. Language, practice-area/court editing, additional profile details and Screen 06 visual parity remain incomplete. No tests, analyzer, device review or hosted writes were performed for this incomplete work. Hosted deletion and live cross-account verification remain unverified; consultation and case-sharing privacy gates remain open.

Latest section 3 checkpoint supersedes the incomplete feature descriptions above: added language, court and active practice-area editing, education and case highlights, PKR entry, and a foreground Android office-location action that requests permission only when tapped, displays coordinates for separate confirmation, and cancels an active request when the activity stops. Existing pin withdrawal remains confirmed. Android versions below API 30 return location unavailable; behavior on physical devices and permission denial/re-entry remains unverified. The supported RLS relationship updates are separate transactions; on failure the UI reports an unconfirmed result and requires reload. Contacts are reloaded before paired updates, but concurrent edits can still race because no compare-and-swap exists. `flutter test --no-pub test/features/lawyer_profile` passed 3 fake/loopback tests; `flutter analyze --no-pub` passed; the Android debug APK built; `git diff --check` passed with line-ending warnings. `adb devices` found no phone, so no device review or full visual parity claim is made. Hosted deletion, real cross-account verification and consultation/case-sharing privacy gaps remain open. No hosted write or migration was performed.

Section 3 resume verification: a delayed resume test exposed that an account refresh could redirect away before the location confirmation. The local flow now coordinates that refresh, rechecks server account status before displaying coordinates, cancels a pending request if the screen is left, and resumes normal account refresh afterward. Fake tests cover delayed resume, suspension during the request, cancellation on leaving, verified-owner gating, explicit confirmation, paired contact preservation, and synthetic loopback pin RPC validation. `flutter test --no-pub test/features/lawyer_profile` passed 6 tests; `flutter analyze --no-pub` found no issues; `flutter build apk --debug --no-pub --dart-define-from-file=supabase.local.json` passed. The real Android permission dialog, timeout, foreground cancellation and visual layout were not verified because `adb devices` showed no device. Relationship updates and contact replacement are not atomic across requests; concurrent edits and partial success remain limitations. No hosted records, migrations, commits or pushes were changed.

Section 3 device review on 21 December: an Android 36 phone ran a separate, internet-disabled synthetic lawyer review package. The production development package was absent from the active Android user, so a fresh development install could not preserve or verify the prior session. English and Urdu/RTL layouts, dark mode, scrolling and the Screen 06 summary were inspected. Supported experience and fee metrics are shown; the reference case-count metric remains omitted under the approved MVP decision. A numeric office-hours range appeared reversed in Urdu and was corrected and rechecked on the device. The Android permission prompt appeared after tapping Share office location. In the isolated review build, delivery of a location sample was replaced with either a synthetic coordinate or no sample; a separate confirmation appeared and was cancelled, the 20-second timeout showed the localized recovery message, and leaving the screen cancelled the pending request. No real sensor coordinate or hosted share was tested. A route refresh previously reset the screen after timeout; account revalidation now preserves the editor while still redirecting on invalid account status. Fake tests cover unsaved edits on failure, account suspension, owner guard, pin confirmation and RPC scoping. Eight lawyer-profile tests and sixteen account/router tests passed, Flutter analysis reported no issues, and the development debug APK built. Real sensor acquisition, the production verified-lawyer session and hosted cross-account/write paths remain unverified. Contacts and relationship updates retain the documented concurrent-edit and partial-success limitations. Hosted history deletion and consultation/case-sharing privacy discoverability remain open.

The final development APK's package ID and signing certificate were compared with the newly installed development package; they matched, and an in-place update and launch succeeded. The start screen was observed. No prior signed-in session was present on this Android user, so session preservation could not be verified.

A further offline review-package run called the actual Android location provider, with its output replaced by synthetic coordinates before reaching Flutter. No location fix arrived within 20 seconds, and the timeout was observed. Successful real-provider acquisition therefore remains unverified. The review package has no internet permission and no hosted pin was shared.

Latest section 3 retry: on the connected Android 36 phone, the separate offline review app displayed the foreground permission prompt and called the Android location provider once. No fix arrived during the 20-second limit; the app returned to the profile. Successful real-location acquisition remains unverified. The review app cannot access the network and would replace a received location before passing it to Flutter. No verified-lawyer session is available in the development installation, so real account authorization and hosted profile or pin writes remain unverified. The previously observed synthetic English, Urdu/RTL and dark layouts, timeout recovery and leave-screen cancellation remain the device evidence. The fresh combined lawyer-profile, account and route suite passed 24 tests, `flutter analyze --no-pub` reported no issues, and the development debug APK built. Section 3 remains in progress pending a successful location fix and applicable live account verification. Android below API 30 currently reports location unavailable and needs support or an approved platform limitation. Phone-sharing withdrawal and case-sharing lifecycle gates, hosted deletion and live cross-account verification remain open; discovery distance and fee rules remain undecided.

Section 3 compatibility follow-up supersedes the prior Android-version limitation: pre-API 30 uses a foreground one-shot listener, a 20-second timeout, and listener removal on cancellation; Android 30 and later retain the existing API. No backend change was made. The Android debug build compiled, but the connected Android 36 device cannot exercise the older branch and no native legacy-device test has run. Two additional fake-backed regressions check that a late profile load is discarded on account switch and a failed relationship update reports an unconfirmed save. The combined profile/account/router suite passed 26 tests and analysis reported no issues. The previously installed offline synthetic review app showed the Urdu profile on the phone; it does not contain the new native change. No new real-location attempt was made because suitable conditions for a fix were not established. Live owner scoping and saves require a separately authorized verified-lawyer session and plan. Contact replacement and relationship operations still have concurrent-edit and partial-success limits. The section remains in progress.

Section 3 latest review: no API 29-or-earlier device was connected and the Android emulator listed no configured virtual devices. The older location listener has compiled but remains unverified at runtime. The current offline synthetic APK, with no internet permission and the current native code, was installed separately and inspected on Android 36. The profile summary was viewed in English and Urdu/RTL in light mode and in both languages with dark mode and 1.3 system text scaling; scrolling was checked in Urdu. The original system appearance and text scale were restored. No location was requested in this review. Fake tests now also cover permission denial, the withdrawal confirmation and uncertain contact saves preserving the other number. The combined profile/account/router suite passed 29 tests, Flutter analysis reported no issues and the debug APK built. A successful genuine location fix, native legacy path, live verified-lawyer owner and cross-account operations remain unverified. The existing contact race and partial relationship update limitations persist. Section 3 remains in progress.

Section 3 acceptance checklist for the locally implemented profile, availability, private contacts and explicit pin controls. One of three runtime/live checks has passed.

1. **Pre-API 30 location listener — blocked.** Use an Android API 29-or-earlier device or configured emulator and an isolated offline build. Exercise permission denial, a successful provider result when available, timeout and leaving the screen, observing that the listener stops. Do not share a pin. The SDK inventory below found no installed system image or configured AVD.
2. **Genuine location acquisition and cancellation passed on API 36.** The offline app received a foreground GPS fix in 18.6 seconds. Tapping Cancel on the existing Urdu confirmation returned to the profile with no pin saved or shared.
3. **Live owner-scoped access and saving — blocked.** The [Screen 06 live-test draft](FLUTTER_INTEGRATION_PLAN.md#screen-06-live-test-draft) awaits owner approval and two authorized synthetic sessions. It covers owner reads, a reversible save, cross-account denial, baseline comparison and restoration. Cleanup requires separate approval. Suspension and role denial remain unverified without suitable pre-existing test identities.

Contact RPC replacement can race concurrent edits; profile, relationship and contact writes are separate and may partially succeed. Failures are reported as unconfirmed and require a reload. These are not resolved by the local checks. The section remains in progress. This checkpoint review made no application-code change and did not rerun tests, analysis or device checks.

Earlier availability check: ADB reported one connected 23129RN51X phone running Android API 36, and the installed Android emulator listed no configured virtual devices. Location services were enabled, but that setting alone did not establish conditions for a genuine fix; no location attempt was made. The documented verified-lawyer live-test session and separately approved owner/cross-account save plan are still unavailable. No legacy runtime, genuine-fix or live Data API acceptance result was obtained; section 3 remains in progress.

**Section 3 device follow-up, 2026-12-21.** `adb devices -l` showed one wireless 23129RN51X on Android 16 (API 36). The separately installed offline Lawyer Review APK matched the local review build. With GPS and network location enabled, the synthetic lawyer profile requested location once using Android's “Only this time” permission. Android recorded GPS delivery about 18.6 seconds after registration and immediately removed the request. The Urdu confirmation dialog displayed both coordinates. Stopped there without confirming, saving or publishing a pin. No coordinate values were recorded in the notes. The development installation was left intact. No source changes or repeat automated checks. The legacy runtime and authorized live checks above remain blocked.

**Cancellation follow-up, 2026-12-21.** Tapped Cancel once in that same offline dialog. The coordinates disappeared, the Urdu profile offered “Share office location” again and no withdrawal action appeared. No location retry or hosted operation occurred. `emulator -list-avds` exited 0 with zero configured virtual devices. The only connected phone runs API 36, so the legacy listener remains unverified. Section 3 stays in progress pending the legacy and authorized live checks.

**Local SDK inventory, 2026-12-21.** Neither `C:\Android\Sdk` nor `%LOCALAPPDATA%\Android\Sdk` contained a `system-images` directory, an installed system-image package or a `system.img` file. Both emulator executables returned exit 0 and no AVDs with `-list-avds`. No API 29-or-earlier runtime was available. No downloads, emulator creation, location checks or hosted operations were performed. Section 3 remains **in progress**.

**Android support review.** The debug merged manifest declares minSdk 24 and Gradle uses `flutter.minSdkVersion`. The PRD calls for a mid-range Android phone without specifying a minimum API. Therefore the current build supports API 24–29 and its pre-30 listener requires runtime verification on a device or configured emulator in that range. This is a build-support conclusion, not an independently specified PRD minimum. The draft live-test write scope and approval request are recorded in the integration plan. No hosted test has been authorized or run.

**Live-test authorization update.** The owner approved the three proposed writes and confirmed that two synthetic verified-lawyer identities are available. Access to their separate authenticated sessions and the required baseline have not yet been established. No live test or hosted write has been performed. API 24–29 runtime verification remains blocked. The section remains in progress.

**Live-test session preparation.** One wireless Android phone was visible. The ignored local configuration contains the development project URL, but the running app's target and lawyer sessions have not been independently confirmed. Bringing the development app forward returned an Android launch timeout; an accessibility check did not establish a signed-in or signed-out screen. No identity or baseline was confirmed and no hosted test write was attempted. Await the owner opening the app and establishing the authorized lawyer sessions. API 24–29 verification remains blocked.

**Further session check.** The Android 36 phone has the development application ID installed and the local configuration names the isolated project. The installed APK does not match the current local debug APK, so its build-time target remains unverified. The app was brought forward, but the accessibility screen tree was unavailable. Neither session nor baseline was confirmed. No hosted writes were attempted. Stop until the installed environment and authorized sessions can be verified without accessing credentials.

**Current-source debug APK and verification, 2026-12-21.** Built `build/submission/haqsathi-current-debug.apk` from the isolated-development configuration. The APK is 207,068,182 bytes, built at 20:51:26 local time, package `com.huzaifawaheed.haqsathi.dev`, signed with the Android debug certificate. The final `flutter analyze --no-pub` reported no issues and the complete Flutter suite passed 181 tests. `git diff --check` passed. The first test run exposed preference-store initialization outside its fallback and an outdated Citizen-profile test expectation after the lawyer profile entry was added. The initialization now falls within the existing error handling and the test retains its Citizen route denial assertions.

On the connected Android 36 phone, the already installed offline synthetic lawyer review app displayed the English lawyer profile. The settings and discovery review apps launched, but screen inspection did not succeed during this pass. No current-source APK installation, hosted operation, account selection, profile save or office-pin sharing was performed. Live populated directory, verified-lawyer owner and cross-account checks, and API 24–29 runtime remain unverified. Lawyer Profile and Availability remains **in progress**.

For the nine grouped requirement sections in the section-by-section chart, the current acceptance-based count is one complete for local development, five partial, three blocked and zero not started. Counting only complete sections gives 1 / 9 = 11.1%; this is a coarse, equally weighted section measure, not an individual FR or release-readiness percentage. Hosted deletion and live isolation remain outside the completed local section's verified scope.

**Submission APK phone check, 2026-12-21.** The existing `build/submission/haqsathi-current-debug.apk` package ID and signing-certificate SHA-256 matched the installed development package. One `adb install -r` completed with exit 0 and Success. Android retained the original first-install timestamp; existing app data was not cleared. On Android 36 the app showed the branded start screen and, after Get started, a provider-waiting screen for an existing sign-in attempt. Its browser state was not established, so no provider action or account selection was attempted. Other role-specific screens were not demonstrated in this run. No hosted write was performed. Screen 06 remains in progress with its legacy and live authorization checks outstanding.

**Implementation-pass review.** The owner authorized work across the remaining approved sections, with comprehensive verification after implementation. Local review confirms existing request and case RPCs and an RLS-governed report insert, but the app flows are not yet implemented. Phone and case withdrawal discoverability, case re-sharing/edit projections and earnings aggregation still need contract review. Rights and emergency guidance require approved legal content and verified sources. Distance and fee-slider rules remain unresolved. These gates do not mean every other part of the unfinished sections is blocked. No application implementation or fresh tests were completed in this review; the implementation pass and final verification remain outstanding. Existing live multi-account, populated directory and Android API 24–29 checks remain unverified. The contact race and partial-save limitations remain.

**Implementation pass in progress.** Added an initial Screen 20 report route, localized form and owner-session-bound insert adapter under existing report RLS. This is unfinished and unverified: duplicate prevention after leaving or restarting the screen and recovery from an uncertain insert require further work, as do accessibility, design parity and automated coverage. Consultation and case app flows remain unimplemented; no tests, analysis, build, device review or hosted operations ran in this pass. Do not treat this increment or the overall implementation pass as complete. The previously recorded legal, privacy-discoverability, earnings, distance and fee gates remain open.

**Further implementation, unverified.** Report attempts now persist a scoped local marker before inserting, preventing a blind retry after navigation or restart while app storage remains intact. The existing contract has no client idempotency identifier, so a lost response cannot be attributed to a particular insert with certainty. The conservative marker also blocks later reports against the same lawyer and requires a reviewed recovery design. Added initial verified-lawyer request and case lists and accept/decline RPC actions with lawyer phone sharing forced off. These screens are incomplete: request creation, case creation/editing, progress and other required workflows are not implemented. All new code, localization, accessibility and design alignment require verification. No tests, analyzer, build or device review were run. Existing legal-content, privacy withdrawal, earnings, distance and fee decisions remain open.

**Further implementation pass, unverified.** Added a consultation request form and RPC adapter with phone sharing fixed off and an attempt marker containing an idempotency key. Added an initial Citizen history screen with owner-filtered question, request and shared-case reads. The marker is conservative and currently blocks another request to the same lawyer after an attempt, including across restart; safe reconciliation and repeat-request handling remain incomplete. History does not yet show shared updates or full case detail. Case creation, editing and progress actions remain unimplemented. No tests, analysis, build, device review or hosted writes were performed. The pass remains in progress.

**Subsequent local implementation, unverified.** The request RPC compares all submitted fields when a key already exists. The client now retains the key across an uncertain attempt, checks the exact owner/key through the existing read policy, and allows an explicit replay with the retained key after the user re-enters details. An exact existing row or confirmed RPC response clears the marker so a later request can use a new key. A missing row does not prove an earlier request cannot still be in flight. Narrative text is not persisted locally; recovery requires re-entry and does not guarantee identical text when no prior row committed. Citizen history now reads client-visible updates and shared-case hearing/withdrawal fields under RLS. Case creation and editing remain to implement. Stage advancement remains unavailable because its RPC also updates active shared snapshots and a separate client-side check cannot guarantee an atomic no-share condition. The implementation pass, tests, analyzer, build and device review remain outstanding.

## Job 10: citizen and lawyer (part 3, 28 December 2026)

- Send Request says what the lawyer sees, asks for a name when none is saved, warns about emergencies and offers "View your request" while one is open.
- History can cancel a request that has no answer, suggests another lawyer after 3 days, and names the next step after acceptance.
- The lawyer's Requests show the citizen's name and city, New Case fills in the name, and Decline asks first.
- Requests, Cases, History, Notices and the application status reload on returning and on pulling down.
- Names, cancelling and the one-open-request rule need migration `20261228120000`. Without it the app works as before.
- Checked: `flutter analyze` clean; `flutter test -j 8` +1662 ~1, all passed. Database tests green on GitHub for `a28bb06`. Not checked on a phone.

## Job 10: lawyer and admin (part 4, 28 December 2026)

- Requests has the design's two switches and says why citizens cannot see a lawyer yet. A save cannot put a profile online without a city and a practice area, and a fee of 0 is confirmed and shown as "Free consultation".
- A suspended lawyer sees the admin's reason, and the suspend dialog warns not to name the reporter.
- The application form says what approval changes.
- One Settings card (language, text size, dark mode, Sign out) on both profiles and behind "Settings" in the Admin Console. The loose Sign out buttons are gone.
- Signing out also removes the emergency contact from the phone; reminders were removed already.
- Checked: `flutter analyze` clean; `flutter test -j 8` +1683 ~1, all passed. Not checked on a phone.

## Job 10: search and walk-through (parts 6 and 7, 28 December 2026)

- The seven phrases that search missed now show the right article first. Only search words were added to the draft articles.
- `test/app/walk_through_test.dart` opens every screen of each account type in English and Urdu and requires a way out, and runs the changes that happen while the app is open.
- One dead end found and fixed: a reinstated lawyer stayed on the account page.
- Checked: `flutter analyze` clean; `flutter test -j 8` +1712 ~1, all passed. Not checked on a phone.

## Job 10: debug APK and report (part 9, 28 December 2026)

- Debug APK built from `e4be530`, kept at `build/logs/job10/app-e4be530.apk`, not installed.
- SHA-256: `374520ec51f627eceb729b503b3af9df5d6035bb7a8e944254b4f976f919a9a0`.
- Report: `build/logs/job_10.md`. Job 9 has not been received.

## Job 9: Google Play preparation (28 December 2026)

- Release builds with `com.huzaifawaheed.haqsathi`, target 36. They refuse to build without a key, a project for real users and a sign-in address. See `docs/release_build.md`.
- Delete my account on every profile. Migration `20261229090000_account_deletion.sql` is tested on GitHub (`37bb298`) and not applied.
- "Not a government app" with official sources, a draft privacy policy in two languages, web pages (not published), Play form drafts.
- Scales icon, name "HaqSathi", green opening screen, store text and banner. Unfinished items are hidden in release builds.
- Print-ready review files in `docs/review/print/`.
- Sign-out keeps no page; the family SMS is in the app's language and has spaces instead of plus signs; three searches put the right article first.
- Checked: `flutter analyze` clean; `flutter test -j 8` +1757 ~1, all passed. Debug APK from `87a23f0` at `build/logs/job9/app-87a23f0.apk`, not installed. Not checked on a phone.
- Emulator check: the release build opens; guest screens checked. Ask Rights now shows search results and a picked article on screen (`01e8625`, +1760 ~1, all passed).

## Job 11: Google Play rules and database changes (28 December 2026)

- Terms of use (draft, two languages), accepted on the privacy page; blocking and unblocking; a lawyer can report a citizen; the admin dismisses, suspends and reinstates; the suspended person reads the reason.
- Privacy policy draft, web pages and data safety notes updated; accounts are for people aged 18 or older; developer name HaqSathi.
- Applied to the development project, each after green tests and with a before and after comparison: account deletion, `20261229150000_terms_reports_blocks.sql` (with the daily clean-up) and `20261230090000_security_hardening.sql`.
- Paper 5 for the lawyer: `docs/review/print/5-terms-of-use`.
- Checked: `flutter analyze` clean; `flutter test -j 8` +1780 ~1, all passed; database tests green on GitHub (533). Release test build and guest screens checked on the emulator. Debug APK `build/logs/job11/app-58647cb.apk`. Not checked on a phone.

## Job 12: last fixes before the phone checks (28 December 2026)

- When one of the two people of an accepted request is suspended or deletes the account, the other person gets one notice, and the request and case cards say that this person is not available, never why. The accepted request stays, so that a wrong suspension can be undone; only a citizen who deletes the account takes the own requests along, as the privacy policy says, and then the lawyer has the notice and the case card. Phone sharing, calling and "New case" are gone from these cards; shared updates stay readable. A citizen can end such a request also when it has a case. Texts of the administrator and of the deletion page corrected (`793b6aa`).
- Migration `20261231090000_account_gone_and_back.sql` with its undo script and 77 new tests (`3a3d0da`). It also keeps a fingerprint of the Google sign-in of a suspended or blocked account for 2 years after its deletion, starts a new account with the same sign-in as suspended with the old reason, puts blocks back, and never stops a sign-up when this step fails. Applied to the development project after green tests on GitHub, with a comparison before and after.
- Privacy policy draft 3, web pages and data safety answers (`f9576a4`); the owner's answers are in [decisions.md](decisions.md).
- Papers 4 and 5 made again (`6c6b915`); papers 0 to 3 are unchanged.
- Checked: `flutter analyze` clean; `flutter test -j 8` +1829 ~1, all passed; 610 database tests green on GitHub (`f9576a4`). Debug APK from `6c6b915` at `build/logs/job12/app-6c6b915.apk`, not installed, SHA-256 `67b77c8ebb89c0cff4c61df24f1e291cf4e747c086617e5182d88e8aa769257c`. Not checked on a phone; the real Google sign-up of a returning person is the last phone check.
