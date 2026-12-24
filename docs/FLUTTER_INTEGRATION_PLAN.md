# Flutter–Supabase integration plan

## Discovery design comparison (2026-12-20)

Frames 09, 14, 15 and 17 of the sole approved HTML reference cover results,
discovery, filters and portfolio. Rounded green initials and mint badges now
use reference colors; multilingual portfolio free text has corrected direction.
The separate fake-backed offline Android build was inspected in English and
Urdu dark for the portfolio and in English for discovery cards. Analysis was
clean and 153 tests passed. Further design work remains for the filter sheet,
Citizen bottom navigation, reference typography and portfolio metrics layout.
Phone paging, filter controls and discovery Urdu/dark still need verification.
Distance, ranking, restricted-state phone withdrawal discovery and live
multi-account testing remain open.

## Stage E recovered portfolio checkpoint (2026-12-20)

The existing local source now includes a read-only lawyer portfolio and a
direct dependency on the previously installed `url_launcher` for explicitly
shared office-pin directions. Fresh analysis reported no issues and all 152
Flutter tests passed. Earlier isolated development public Data API reads returned
HTTP 200 with zero directory/category/portfolio rows; populated and authenticated
behavior remains unverified. Earlier offline phone evidence covers English name
search and a category empty result. The phone was not connected in the recovery
session, leaving the remaining discovery and portfolio device review pending.
Distance and ranking rules and restricted-state phone withdrawal discoverability
remain open. No hosted writes were performed in this recovery.

## Stage E read-only discovery increment (2026-12-20)

FR-27 implementation review is complete with live administrator/applicant
authentication, JWT/Data API decisions, cross-account isolation and resulting
live routing still unverified. Screen 12's missing details are recorded in
TASKS.md. The pending review contract has no submission-revision parameter;
concurrent reviews of a later resubmission with an unchanged license need
separate contract review. The existing rollback SQL and offline phone evidence
remain distinct from real multi-actor verification.

The first independent Stage E slice implements read-only city/name/category/
fee search and paginated available-lawyer cards using the current RLS-protected
public profile and relationship tables. It follows the search, category and
card hierarchy in Screens 09, 14 and 15 and uses the existing authenticated
account entry point until the full Citizen shell exists. Nine local tests passed
with fake repositories and loopback SDK responses. Full Flutter suite passed
148 tests, analysis had zero issues, and the debug APK built. No new directory
phone or live Data API tests were performed. Production data is not
fabricated. Distance, ranking, portfolio, additional filters, lawyer profile
editing, requests and notifications remain later work. The city-centre source
and ranking metric require review, and the restricted-state phone withdrawal
discoverability gate applies before implementing the complete consultation flow.

## Administrator offline Android review (2026-12-20)

The full suite passed 139 tests after the approval confirmation test addition.
The offline, separately packaged admin demo on Android covered the synthetic
queue, approval and rejection dialogs, required reason, keyboard, scrolling,
English light and Urdu RTL/dark, loading, error and retry. Fake approval and
rejection removed the selected queue item. The phone exposed a first-person
city label and a visual difference from Screen 12's rejection treatment; both
were corrected, with localized label assertions and theme-aware error colors.
The final analyzer run was clean and all 139 Flutter tests passed again. The
rebuilt offline APK was installed and the fixes visually verified. Review
evidence resides in ignored `local-evidence/device-review-2026-12/simulated-admin/`.
The admin review RPC cannot supply document scans, education/enrolment,
specialty, court-match or independent bar-list verification evidence. A recent
decisions section is outside the pending-queue increment. The fake review
never initializes Supabase. Actual administrator/applicant end-to-end and
Data API behavior remain unverified; the existing development session and
records were left intact.

## Administrator lawyer application review (2026-12-20)

Owner accepted D2 for continued development with live end-to-end limitations
and approved FR-27. The app now has an active, consented administrator route
for the pending queue and explicit approve/reject actions using the existing
server-authoritative RPCs. Approval confirms independent license verification;
rejection requires a reason. Account switches discard stale responses and an
uncertain decision requires a fresh queue read before another action. English,
Urdu/RTL and dark responsive behavior have fake-backed coverage. Analyzer passed
and the full Flutter suite passed 138 tests; real administrator/applicant Data
API and device workflows are not yet verified. Screen 12 includes scans and
other details not exposed by the current contract, so they are not fabricated.
The debug APK built. A subsequent test-only addition verified the approval
confirmation; the focused administrator suite then passed 9 tests.

## D2 database-only verification (2026-12-20)

The owner-approved synthetic transaction passed 35 focused pgTAP assertions
for application, review, correction, authorization and isolation. Independent
before/after row counts and fingerprints matched across all 22 application
tables and auth.users, and the consent-function fingerprint was unchanged.
The transaction used simulated claims and does not verify Google sign-in, real
JWT validation, the Data API, the phone UI or concurrency. Real multi-account
end-to-end testing remains blocked on appropriate test identities.

## D2 live-test preflight (2026-12-20)

The owner authorized the synthetic applicant/admin and isolation test writes.
Read-only verification reached the intended development tenant over TLS 1.3,
confirmed four expected recorded migration versions and the expected RPC/role
grants, and found one existing Auth user with no lawyer applications. The three
distinct owner-controlled Google test identities required by the live plan are
not yet confirmed available. No fixture was created; live phone and independent
multi-account contract tests remain unexecuted. A separate approval is required
after inventory and before any cleanup.

## D2 device update and future live testing (2026-12-20)

The development debug APK containing the latest D2 presentation fixes was
installed over the phone's existing app after package and signing-certificate
verification. The signed-in account screen remained available; no application
was submitted. The last full suite passed 130 tests and analysis reported no
issues after those source changes; neither was rerun for this device update.
The isolated synthetic applicant/admin test and scoped cleanup proposal is in
[D2_LIVE_TEST_PLAN.md](D2_LIVE_TEST_PLAN.md). The owner subsequently approved
synthetic provisioning and live tests; fixture cleanup still requires separate
approval after an exact inventory.

Stages A, B, C1 and C2 were accepted. The Stage C3 entry, status and consent
screens are implemented. Stage D1 was implemented and reviewed on the phone;
the owner has approved the applicant increment, Stage D2. Administrator review
and subsequent stages remain outside this increment.
Database foundation is complete for development purposes on
`haqsathi-app` (`sobgiohswfmnifhkynbu`). Hosted provider changes and migrations
require separate approval.

## Stage D1 — Citizen Profile and Private Contacts (20 December 2026)

Screen 16 is available from **My Profile** on the signed-in account screen.
The route `/citizen/profile` uses the same ownership check as the entry
button and Riverpod controller. A matching authenticated session, active
Citizen account, current reviewed consent and completed registration-choice
handling are required. Pending and rejected applicants remain Citizens.
Inactive accounts, suspended lawyers, verified lawyers and admins cannot
open this Citizen route. Sign-out remains available during loading and saving.

The approved FR-3 and FR-35 fields are name, city, phone number and emergency
contact number. The bilingual, scrollable form uses the current locale and
theme. It shows a linked provider label only for a single recognized SDK
identity. This label has no authorization effect. Blank fields clear to SQL
`NULL`. Name and city accept up to 120 characters each. Phone inputs allow
3 or more digits within 32 characters, common formatting and Urdu numerals.
This is input validation only. No number is verified by SMS.

- Read the caller's `profiles` row and `get_my_contacts()`. Missing rows,
  malformed responses and mismatched identities cannot open a blank editor.
- **Save Profile** updates changed groups only. The owner-filtered update
  writes `display_name` and `city` and requires the owner's returned row.
  `set_my_contacts(p_phone, p_emergency_phone)` replaces the pair together.
  Each request uses the checked SDK session. No contact fields enter the
  profile table, local preferences or route parameters.
- The two calls commit independently. If the second fails, show which fields
  were confirmed and allow explicit retry of outstanding changes. Access
  denial hides private fields and requires account revalidation. A lost
  response cannot establish whether the server committed a change. Reopen
  the profile to check. Concurrent edits on two devices have no version check.
- Leaving the screen, rechecking authority, changing users or signing out
  discards the in-memory editor. Stale results cannot populate a new form
  or start the next write. An already dispatched request may still finish
  for its original owner. The form does not grant sharing permission.
  Existing accepted-request permissions apply to the current phone number.
  The emergency number stays private.

Activity summaries, persistent preferences, history deletion, lawyer
applications and administrator review remain outside D1. The next proposed
increment is applicant status and an explicit lawyer application flow, with
separate review of the form and rejection/resubmission experience.

Stage D2 design review found no applicant credential form, pending status or
rejection/resubmission screen in the approved 25-frame reference. Screen 12 is
the administrator review screen and Screen 06 is a verified lawyer's profile.
The owner approved adapting existing entry/profile components for the applicant
form and status view. The existing RPCs expose submitted license, bar council,
status and rejection reason. No document upload or administrator review is
included in D2.

The active, currently consented Citizen can open the lawyer application from
the account screen. An explicit submit sends the full name, license and council using
`submit_lawyer_application`. Pending applications cannot be resubmitted.
Rejected applications display the reason and editable submitted credentials.
After submission, account status is refreshed and application status is read
again. A failed submission response blocks repeat submission until a status
refresh because the server may have committed. RPC calls are bound to the
checked session; stale responses and account changes cannot restore old UI
state. The Citizen role and D1 profile remain available. Authority stays with
the database. Lawyer draft-profile fields beyond D1 name and city are not part
of this increment and require a later profile workflow.

Physical-device checkpoint: the earlier load error was traced to the SDK's
`maybeSingle()` handling of a zero-row PGRST116 response. The development RPC
returned HTTP 200 and an empty array using a bounded GET. The adapter now checks
that list's cardinality and contents. A same-signature debug update preserved
the session, and the phone showed the form with its complete title. Analyzer
and 31 focused tests passed. No application submission or hosted write was
performed. Pending/rejected states and multi-account isolation remain
unverified on the device.

An isolated fake-only Android review subsequently covered pending and rejected
screens in English light and Urdu RTL/dark. The review APK has a separate
package, no Internet permission and no Supabase initialization. Pending now
shows Citizen status instead of prompting another submission, and rejection
reasons use their own text direction. Analyzer and the complete 130-test suite
passed. These synthetic screens do not verify live application submissions,
admin decisions or cross-account isolation.

The initial phone form review found truncated validation text, stale errors
after editing and stale English errors on switching to Urdu. The subsequent
fix allows wrapping, revalidates on interaction and refreshes messages after
locale changes. Analyzer and 32 focused tests passed. A same-signature debug
update retained the session; the phone confirmed wrapped guidance, correction
and both language changes, including Urdu RTL in dark mode. Synthetic input was
discarded and English/light mode restored. At that checkpoint pending/rejected
phone states were untested; the later synthetic review is recorded above. No
application was submitted or hosted record modified.

**Historical local verification** passed with zero analyzer issues, 114 Flutter tests
(31 new), a separately run synthetic rendering check and a debug APK with the
approved development package. The new tests cover validation, filtered reads
and writes, partial saves, retry, session isolation, guarded navigation, RTL,
dark mode, keyboard insets and large text. The SDK adapter used a loopback
server. At that checkpoint no live profile operation or D1 device run had been
performed. Subsequent phone review and owner-approved City and private-contact
save/restoration tests passed with read-only database confirmation. Live
cross-account isolation remains unverified. See `TASKS.md` for details.

## First live Google development checkpoint

Targeted verification: `flutter test
test/features/auth/authentication_controller_test.dart` exited 0 with all 26
tests passing, including the fake-repository duplicate-launch test. Live
duplicate-attempt prevention on the phone remains untested.

Latest reported device state: HaqSathi is foregrounded with the signed-in
workspace placeholder. Chrome has activity, but the original Google page's
state is unknown. The live duplicate-attempt test remains untested. Source
inspection found a controller guard and an existing fake-repository test for
pending and awaiting provider launches; no test was rerun in this checkpoint.

Duplicate-attempt test: Codex observed signed-out entry after normal sign-out and
one Google tap opening Chrome. Foreground state changed before inspection could
continue, so no second tap was performed and duplicate-attempt prevention is
unverified. The Google flow may remain open; do not assume browser closure.

Google retry: the owner reports completing the existing Google flow and seeing
the signed-in workspace-placeholder screen. This is an owner-observed app
result; no independent server verification was performed for that retry.

Google retry continuation: Codex observed signed-out entry, initiated one Google
attempt, observed Chrome foreground and then the app's provider-waiting screen.
Owner account selection and return are pending; successful retry and duplicate
attempt prevention are not established. No second OAuth attempt was started.

The owner reports closing the Google sign-in page and acknowledging it in the
app; the Sign in / Create account screen returned. Codex independently observed
the entry screen afterward. The earlier warning discrepancy remains unexplained.

Retry precheck: the owner reported closing the Google page and tapping its
browser-closed acknowledgement, but a subsequent app screenshot still showed
the cleared-choice/browser warning and acknowledgement button. A read-only
check showed an active Citizen with current consent, zero Auth sessions, zero
lawyer applications, and one profile, contact and consent row each. The cause
of the screen discrepancy is unknown. Retry and duplicate-attempt tests stopped
before a new OAuth launch; a product or implementation defect is not yet proven.

During the signed-out continuation, the owner reported selecting a Google
account. A subsequent read-only check still showed zero Auth sessions, an active
Citizen with current consent, zero lawyer applications and preserved profile,
contact and consent rows. The app still displayed its cleared-choice/browser
warning. The browser's closure and the selection outcome were not established;
no browser-closed acknowledgement or retry was performed.

The owner later explicitly authorized normal sign-out, including Auth-session
revocation. Codex observed the Android signed-out entry screen and verified
read-only that Auth sessions became zero while the sole active Citizen and its
profile, contact and consent receipt remained. Restarting the app without
clearing data returned to the signed-out start. With Lawyer interest selected,
Google opened without an account being selected; the app showed provider-waiting
guidance. Following an app process restart, entering the app restored waiting
state with no provider-launch control. Returning to sign-in cleared the choice
and displayed the browser-may-still-be-open warning. A further read-only check
showed zero sessions and lawyer applications and preserved application rows.
Browser closure, actual retry, concurrent duplicate taps and 30-minute expiry
were not verified at this checkpoint. The earlier connection-refused error
remains unexplained.

Subsequent Android checks used the existing signed-in Citizen. Codex selected
and confirmed Lawyer interest locally, then selected and confirmed Citizen
interest; each returned to the account screen. The development database still
reported an active Citizen with current consent and zero lawyer applications.
After Codex stopped and restarted the development app process without clearing
data, the app again reached the signed-in account screen. The final read-only
check showed one Auth session, active Citizen status, current consent and zero
lawyer applications. These checks do not cover fresh OAuth registration, account
switches or every sign-in lifecycle. Sign-out and new signed-out attempts were
not repeated because session revocation may delete session records, which the
owner prohibited in this checkpoint. The previous connection error remains
unexplained. Evidence is local and Git-ignored.

The owner later completed the existing Google browser flow after abandoning the
Lawyer choice. Codex observed the signed-in account screen and opened its fresh
registration-interest selector: neither role was selected and confirmation was
disabled. A read-only check showed the account remained an active Citizen with
current consent, one Auth session and no lawyer application. The observed
late-return authorization and fresh-choice criteria passed. The earlier browser
connection-refused error remains unexplained.

2026-12-18 continuation: the phone was on its home screen. The subsequent
recent-activity metadata did not identify a Chrome or custom-tab activity; the
original browser page's state could not be established. No replacement OAuth
attempt or browser-closed acknowledgement was made. A read-only check found the
sole Google account active as Citizen with current consent, zero sessions and
zero lawyer applications. This is a pre-test state, not a late-return result;
the continuation stopped without passing any new scenario.

Late-return continuation: the owner reported an abandoned Lawyer choice and an
open browser. A device screenshot independently showed the cleared-choice
warning; no browser-closed acknowledgement was pressed. A read-only database
check showed the sole Google user as an active Citizen with current consent,
zero Auth sessions and zero lawyer applications. An Android app-switch command
did not return and was terminated; a subsequent screenshot still showed the
warning. The browser's present state and any late-return result are unverified;
device interaction stopped. The screenshots remain local and ignored.

The owner reports configuring the Google provider and Android redirect in the
isolated development project. On the Android device, the owner observed Google
sign-in returning to the app, account and consent resolution, restoration after
closing and reopening, sign-out, and remaining signed out after another reopen.
These observations are not independent device verification by Codex.

Separately, a read-only development database check found one Auth user with a
Google identity, Citizen role, active account and current consent. A subsequent
count-only read-only inventory found one matching profile, role, contact and
consent receipt, one Auth identity, zero Auth sessions and no rows in the other
18 application tables. It did not display or independently identify the user;
the owner must privately confirm the test identity. Other Auth platform and audit
records were not fully inventoried. The retained account is not a cleanup pass.

Before any separately approved cleanup, record the exact user UUID privately,
recheck the live inventory and restrictive foreign keys, and review a targeted
plan for the four matching application records and managed Auth identity/user.
Application-row cleanup and a supported Auth deletion may require separate
operations; design recovery for an intermediate failure. Preserve platform and
unrelated records, and stop on unexpected dependencies or ambiguous identity.
Do not use the prior concurrency-fixture cleanup. Retention policy and any
irreversible deletion still require explicit approval.

The owner later reports selecting Create account → Lawyer, opening Google,
returning without completing sign-in, and using the return-to-signed-out action.
The entry screen returned and neither role card was selected when Create account
was reopened. This records an owner-observed UI result only; provider waiting
guidance and backend role/application state were not independently checked.

Other Google cancellation/error variants and registration-intent
expiry, restart, account switching, Citizen/Lawyer confirmation and duplicate-launch
behavior remain untested; so do Facebook and lawyer onboarding. The 83 Flutter
tests were fake-backed; no new Flutter suite was run for this documentation
checkpoint. Historical statements below about no Google provider setup or no
live OAuth describe earlier checkpoints and are superseded by this section.

## Registration-intent and Android development callback follow-up

### Review corrections — 17 December 2026

The Android debug callback predicate now accepts only the expected PKCE code
response or a constrained provider-error response. It rejects duplicates,
unexpected keys, token-bearing responses, malformed values and mixed query and
fragment responses before the SDK handles them; it does not log the URL. The
installed SDK still owns PKCE exchange. Real provider callback formats and
cancellation have not been tested live.

The role card is cleared visually when an attempt is dismissed, fails or
expires. An authenticated active account with recognized current consent can
explicitly choose registration interest again from the account screen; this
also covers expiry while consent was pending without requiring sign-out. The
choice is local and does not submit an application or change the server role.

Only Android debug variants are enabled; release and profile variants are
disabled and debug signing is no longer configured for release. Independently,
the app refuses to initialize the development backend outside debug mode.
Release identity, signing, environment configuration and App Links remain
unapproved. Android debug opts out of cloud backup using `allowBackup=false`;
some device-to-device transfer behavior can vary by Android version and vendor
and has not been device-tested.

The local attempt record holds the choice, start time, provider/flow flags and,
after session binding, an opaque user ID needed to reject account switches. It
contains no password, token or role grant. Expiry is logical while running and
at the next start, not guaranteed physical deletion while the process is
stopped. The prior owner-approved choice-free browser safety marker remains;
closing an external browser cannot be independently verified by the app.

The owner approved allowing Google or Facebook sign-in to create a Citizen
account when the person has no existing account. Existing server roles and
application status take precedence, and registration interest cannot grant a
role or submit an application. This decision does not itself change provider
settings or confirm their current behavior. The English and Urdu entry-screen
notice explains that continuing may create a Citizen account; provider launch
still does not imply a successful sign-in. Before live testing, separately
approve provider configuration and synthetic accounts; verify signup behavior,
actual provider error formats, callback handling and account cleanup.

The social-entry wording update passed localization generation, Flutter
analysis and all 83 fake-backed Flutter tests. Live social account creation
and the hosted signup setting remain unverified.

Verification: localization generation and Flutter analysis passed; 82
fake-backed Flutter tests passed. The Android debug build succeeded and the
merged manifest confirms the scoped callback and backup setting. A negative
release APK build exited 1 without producing a release APK; the independent
bootstrap test confirms that non-debug initialization is rejected.

The four newer real-app screenshots were hash-verified into the ignored
`local-evidence/device-review-2026-12/real-app/registration-review-2026-12-16/`
folder; simulated DEMO captures remain separate.

The owner approved a non-authoritative citizen/lawyer registration choice. The
choice is stored locally for at most 30 minutes, with no credentials or role
grant. After an SDK session event the account and current consent are resolved
using the existing server contracts, then the user explicitly confirms the
choice. Existing role and applicant status are shown and remain authoritative;
this screen never submits a lawyer application. Pending and rejected applicants
remain citizens until administrator approval. The separate application form is
not implemented in this slice.

Dismissal clears the choice but cannot close an external browser. A local
choice-free marker prevents another launch until a result arrives or the user
explicitly confirms that the browser was closed. On expiry the choice is also
cleared and the marker remains. Following such acknowledgement, a subsequent
return is treated as ambiguous: the user must choose again for the resolved
account. A cold start with an already restored session and an unbound choice,
or an account switch, also discards the old choice and requests a fresh one.
The app cannot independently prove that a browser was closed; SDK PKCE and the
server remain responsible for authentication. A current consent, active account
and the existing restrictions still govern access. Local timestamps and this
marker are UX safeguards, not authorization controls.
Expiry is enforced by a timer while the app is running and on its next start.
If the process is terminated, the device can retain the expired preference on
disk until the next launch; it cannot be consumed after expiry. Strict physical
deletion while the app is not running would require a separately reviewed
platform-backed approach. No OAuth tokens or role grants are stored there.

`shared_preferences` was promoted from an already installed transitive package
to a direct dependency for the local, short-lived flow state. It stores no
OAuth tokens or passwords. The SDK continues to own PKCE and its verifier.
SDK debug logging is disabled to avoid exposing provider or callback details.

Only Android **debug** builds use application ID
`com.huzaifawaheed.haqsathi.dev`; the existing placeholder release identity is
not an approved release configuration. Installing the new ID creates a
separate Android installation. The debug-only manifest accepts exactly
`com.huzaifawaheed.haqsathi.dev://auth/callback`, and the SDK launch and callback
predicate use the same URI. Flutter's built-in deep-link handler is disabled
for this debug manifest so the SDK's app-links handler owns the callback.
Custom schemes can be claimed by another app; verified HTTPS App Links, a
release application ID, release signing, domain ownership and production OAuth
configuration remain separate decisions. No live provider return is verified.

### Future live OAuth setup (not performed)

After separately approving provider configuration and synthetic account
lifecycle, use only development project `sobgiohswfmnifhkynbu`:

1. In Supabase Authentication > URL Configuration, add the exact redirect
   `com.huzaifawaheed.haqsathi.dev://auth/callback` to Redirect URLs. Do not
   replace the Site URL merely to add this mobile redirect.
2. In Google Cloud, configure the OAuth consent/audience and appropriate test
   users; create a **web application** OAuth client for this browser-based
   Supabase flow and register the provider-to-Supabase redirect
   `https://sobgiohswfmnifhkynbu.supabase.co/auth/v1/callback`. Enter its client
   ID and secret only in the development Supabase Google provider settings.
3. In Meta for Developers, configure Facebook Login and testing users, enable
   `public_profile` and `email` as required, and add the same HTTPS Supabase
   callback under Valid OAuth Redirect URIs. Enter the app ID and secret only in
   the development Supabase Facebook provider settings.
4. Separately approve a live test and cleanup plan before signing in; exercise
   browser cancellation, cold start, account switches, consent and late
   returns. A provider callback to Supabase is distinct from Supabase's
   redirect back to Android. Never place provider secrets in Flutter.

The local Flutter suite passed 76 tests and `flutter analyze --no-pub` reported
no issues. The tests exercise fakes and do not verify real provider behavior,
PKCE callback delivery or hosted account operations. `flutter gen-l10n` passed.
The debug APK built and launched on the wireless Android 16 phone. Signed-out
entry, both role cards and Lawyer selection were inspected; no provider was
opened. Confirmation and account states were exercised only with fakes. A
final copy clarification was subsequently made so the Lawyer card expresses
interest without implying that the future application form is available.

The older sections below describe historical checkpoints; this follow-up
supersedes their statements that registration intent and the development
Android callback were undecided or absent.

## Stage C1 — authentication foundation

Google and Facebook are the only implemented providers. Email/password is
excluded, and phone OTP remains deferred. The domain repository exposes only
session identity and safe failures; its Supabase adapter maps SDK events,
restores sessions, launches OAuth and signs out locally. Riverpod observes
events, handles expiry and refresh, suppresses duplicate submissions and stale
responses, and disposes its subscription. Launching or dismissing the browser
wait does not prove authentication or cancel the external browser. A subsequent
SDK session event remains authoritative. The controller never grants a role or
consent; C2 must obtain those from the existing server-authoritative contract.

Tests use fake repositories and a mocked launcher; no hosted sign-in was run.
`flutter gen-l10n` and `flutter analyze --no-pub` passed, and the full offline
Flutter suite passed 32 tests, including the existing 14 bootstrap tests.
Before a real Android OAuth test, separately review and configure the development
provider credentials, callback/deep link, redirect allowlist and provider costs,
and approve a synthetic account lifecycle. No redirects, provider settings or
live authentication are claimed verified here. Keep the privacy-withdrawal and
case-sharing contract gaps below as gates for their affected later stages.

## Stage C2 — account resolution and route guards (historical checkpoint)

The deployed `get_my_account_status()` returns `account_role_text`, `is_active`,
nullable `lawyer_status`, `required_consent_version`, and `has_current_consent`.
It selects the caller's account row using `auth.uid()`; no row, unknown enums,
missing fields and malformed values fail closed. This already includes the
application status, so C2 does not fetch the detailed credentials and reasons
returned by `get_my_lawyer_application()`. The RPC supplies a consent version
and acceptance flag, not the consent text. C2 recognizes only the English
`privacy-safety-v1` text approved for development; future versions need a
reviewed local copy and explicit update. The reviewed Urdu text remains a
production gate.

Riverpod resolves account status only after authentication and exposes loading,
signed-out, ready and recoverable-error states. New auth events, identity
changes and app resume trigger a new server read; generation checks discard
stale responses, and failures do not retain an earlier ready status. Retry is
exposed by the controller. A stable GoRouter uses a refresh listener; its only
implemented route is the public branded `/` screen. Unregistered paths return
to `/`. A reusable policy denies protected test routes unless the account is
active, has recognized current consent, and has the required server role; a
lawyer also needs verified status. Pending or rejected applicants remain
citizens. RLS and the backend RPCs remain authoritative.

No real role, consent, restricted-account, error or retry screens exist in this
stage. The public fallback cannot yet explain why access was denied or accept
consent; C3 and later slices must add reviewed UI and explicit route
requirements. Future privacy-withdrawal routes must follow the existing
exceptions for active suspended lawyers and outdated consent, not blindly use
the general consent-gated policy. No real authenticated RPC, OAuth, provider
setup or Android callback was exercised; tests use fakes and a test-only route.
Changes on the server while the app remains foregrounded are not pushed to this
controller; RLS enforces access and later workflows must refresh after changes.
`flutter analyze --no-pub` passed with no issues and the complete offline
Flutter suite passed 48 tests.

## Stage C3 — authentication, account status and development consent

The branded start opens `/auth`; Google and Facebook use the existing C1
controller. Launching a browser shows a waiting state, not a successful login;
the user can return to sign-in after cancellation. The `/account` route shows
resolution loading, retryable failure, inactive or suspended status, and a
ready state with sign-out. `/consent` shows the exact six English paragraphs
approved for development testing and an explicit English-only/Urdu-review
notice. Decline records nothing and offers review or sign-out. Explicit accept
calls the existing `record_consent_acceptance` RPC with the recognized version;
duplicate submissions are blocked, stale completions are ignored, and account
status is fetched again before the user proceeds. An unknown required version
has no accept action. Entry navigation shares C2 consent checks and fails
closed on account or auth errors; RLS and RPCs remain authoritative.

The reference does not specify loading, restricted and error screens; these
use its green branding and rounded-card language and need design review. Role
selection and lawyer application onboarding are not implemented: the mockup's
role cards cannot grant a role, and retaining a requested lawyer-registration
intent through OAuth needs an approved workflow. Phone OTP stays deferred.
The development consent is not a reviewed Urdu or production consent. The
account-ready screen is a status destination, not an implemented role shell;
privacy-withdrawal access still requires resolution of the existing contract
and discoverability gaps before those features are built.

Widget tests use fake repositories only; no live OAuth, Auth user, provider
change, consent RPC or hosted write was performed. Android browser callback,
deep-link configuration, real provider cancellation, device visual/RTL/dark
mode checks, and approved synthetic end-to-end testing remain unverified.
`flutter gen-l10n` and `flutter analyze --no-pub` exited 0; the complete
offline Flutter suite passed 56 tests. The six consent paragraphs were checked
against the approved development copy in `SUPABASE.md`.

## C2/C3 entry-flow follow-up

The earlier Android review screenshots are preserved locally under the ignored
`local-evidence/device-review-2026-12/` directory, split between `real-app/`
and `simulated-demo/`. The included note identifies the synthetic data and
demo-only control. These are local evidence, not application assets.

An active suspended lawyer who lacks recognized current consent can now reach
the consent screen. The screen identifies the suspension; after accepting the
exact current version, account status is refreshed and the lawyer returns to
the restricted state. Inactive accounts cannot reach the consent action, and
the lawyer role guard still requires verified credentials. Unknown consent
versions remain unavailable. The English development-only copy is unchanged;
reviewed Urdu consent remains a release gate.

The entry screens now offer an English/Urdu switch using Riverpod and the
existing localization delegates. It is a session-only display preference and
returns to the platform locale after process restart; it neither changes server
account data nor substitutes an unreviewed Urdu consent translation. The
reference's role cards remain unimplemented: a selection must not imply a
lawyer role or an application already submitted.

**Registration intent decision:** the existing Auth trigger creates a citizen;
`submit_lawyer_application` separately requires active citizen status, current
consent, a full name, a license and a bar council. An authorized admin decides approval.
The UI does not yet have a lawyer application screen, and no approved contract
defines where and how a pending choice survives OAuth cancellation, app death,
identity switching or an existing-account login. Before implementing the role
cards, agree on a short-lived, non-authoritative local intent and explicit
post-auth confirmation and application handoff; no metadata value can grant a
role. No backend change is assumed.

**Android callback decision:** the Android application ID is still the
`com.example.haqsathi` placeholder. The manifest has no OAuth deep-link filter,
and the OAuth launch supplies no redirect URI. The required app identifier,
callback URI and Supabase allowlist have not been established. Do not invent a
scheme or change provider settings: approve the app ID and callback strategy,
then configure the exact matching URI and verify the Android return flow with
separately approved synthetic accounts. Custom schemes also require careful
handling of potential interception; see the [Supabase native mobile deep-link
guide](https://supabase.com/docs/guides/auth/native-mobile-deep-linking) and
[redirect URL guide](https://supabase.com/docs/guides/auth/redirect-urls).

The approved reference includes role cards, a language switch, adjacent social
buttons and privacy feature cards. This follow-up implements the language
switch and consent-routing correction. Role cards are blocked as above; the
remaining visual differences and deferred phone OTP are not represented as
working features. No live OAuth or hosted mutation was performed.
The follow-up passed `flutter analyze --no-pub` and all 59 Flutter tests,
including the suspended-consent and English/Urdu switch regressions. No ARB
messages changed, so localization regeneration was not required.
The updated real debug app also launched on the wireless Android phone; its
signed-out entry screen switched English → Urdu → English without launching a
provider. The resulting real-app screenshots are in the ignored evidence
folder. The suspended-consent path has only fake-backed test coverage; it was
not exercised against an authenticated hosted account.

## Stage A Flutter baseline (historical)

- `lib/main.dart` initializes Flutter bindings, reads `SUPABASE_URL` and
  `SUPABASE_PUBLISHABLE_KEY` using `String.fromEnvironment`, fails on missing
  values, initializes Supabase, and starts the existing Riverpod `ProviderScope`.
- `HaqSathiApp` supplies `MaterialApp.router`, light/dark `AppTheme`, localization
  delegates and supported locales. The GoRouter provider owns and disposes one
  router. Its sole `/` route renders a static `AppStartScreen` with the HS mark
  and localized title. English and Urdu ARBs contain only the application title.
- The theme provides basic Material 3 colors; there are no reusable feature
  components, role shells, implemented reference screens, authentication flows,
  data repositories, domain models, session listeners, or feature providers.
  The approved HTML is the visual source for all future screens; there is no
  finished app UI to claim as already integrated.
- `pubspec.lock` records Flutter Riverpod 3.5.0, GoRouter 18.2.0,
  supabase_flutter 2.18.5, material_ui 1.13.0 and intl 0.20.3. Flutter SDK
  localization and `flutter_test` are present; the SDK `integration_test`
  dependency is not currently declared. Do not add packages in Stage A.
- On this Windows workspace, with process-local `PUB_CACHE` set to the ignored
  same-drive `.pub-cache`, `flutter analyze --no-pub` exited 0 with no issues;
  `flutter test --no-pub` exited 0 with one passing shell widget test. No app
  launch, Android build, hosted connection or device test was performed in
  Stage A. The sandboxed Flutter command stalled before output; the installed
  SDK outside the workspace worked when the analyzer/test were run with the
  required execution access. The shell test does not exercise `main()` or Auth.
- Git already contains extensive uncommitted earlier database, documentation,
  test and diagnostic changes, including a modified core migration relative to
  Git, a deleted superseded migration and three untracked applied migrations.
  Their deployed-baseline hashes were independently verified earlier. Preserve
  all existing changes; do not infer a clean tree from the older checkpoint.

## Target and configuration gate

The ignored `supabase.local.json` now targets the isolated development URL
`https://sobgiohswfmnifhkynbu.supabase.co` and the matching default development
publishable key retrieved without revealing its value. It remains Git-ignored;
`supabase.local.example.json` contains placeholders only. Never use the original
project key or put privileged credentials in client configuration. Publishable
keys are client-visible and RLS remains the security boundary.

Stage B retains initialization in `main.dart`, but validates the exact allowed
development URL and the SHA-256 fingerprint of the verified development
publishable key before initialization. This offline pin catches accidental
project/key mismatches; it is not a secret or authorization mechanism. Key
rotation requires a reviewed source pin update along with the ignored local
configuration. Missing/invalid config and SDK initialization failures show
localized safe messages without displaying supplied values or SDK errors.

The existing Riverpod scope/GoRouter/theme/start screen remain;
`supabaseClientProvider` is overrideable for tests. `crypto` 3.0.8, already
present transitively, was promoted to a direct dependency via offline
resolution to implement SHA-256 pin checking; no new package version was
downloaded. `flutter analyze --no-pub` passed;
`flutter test --no-pub --dart-define-from-file=supabase.local.json` passed
14 tests, including the locally configured pin. A guarded, read-only Auth
settings GET to the development project returned HTTP 200. This is not Auth,
app startup on a device, or an end-to-end backend test.

## Architecture and authorization

Riverpod and GoRouter are appropriate for the existing shell and feature-first
design; there is no evidence to add a competing state manager, DI framework,
HTTP layer or navigation framework. Keep the router provider's lifecycle stable:
avoid recreating it on every auth event; refresh redirects through a properly
disposed notifier/listener. Handle startup, deep links, redirect loops, back
navigation and delayed status without briefly rendering protected pages.

Use small feature-first layers, creating only what each slice needs:

```text
widget / route -> Riverpod controller -> domain repository contract
               -> Supabase adapter / local content -> typed model or failure
```

Domain models and repository contracts remain pure Dart and immutable; data
adapters own Supabase response mapping, bounded queries, null/enum handling and
error translation. Use provider overrides and fakes in tests. Keep DTOs separate
from entities where mapping or privacy requires it; do not build a generic CRUD
framework. Map timestamps explicitly, PKR amounts as integer paisa, and the six
case stages to 0/20/40/60/80/100 workflow progress, never win probability.
Case-share DTOs cannot contain private client names, notes, fees or reminders.

Wrap the installed Supabase Auth API in an auth repository and observe
`onAuthStateChange`, including initial/restored, signed-in, signed-out, refresh,
recovery and stream error states. Dispose the listener. On restoration, refresh,
resume and relevant workflow changes, fetch `get_my_account_status()` and treat
the database as authoritative: `account_role_text`, `is_active`,
`lawyer_status`, `required_consent_version`, `has_current_consent`. Validate
unexpected/empty responses fail closed; do not infer privileges from signup
selection, `user_metadata`, cached JWT fields or a local route guard.

Routing must distinguish signed-out, loading, error/offline, inactive, missing
current consent, citizen, lawyer applicant, verified lawyer, suspended lawyer
and admin. A pending or rejected lawyer applicant is still a **citizen database
role** until an admin approves the application; `lawyer_status` and
`get_my_lawyer_application()` drive the applicant UI. Only trusted operators
provision admins. Re-fetch state after review, suspension, reinstatement and
consent changes. The backend enforces access independently of UI; clear
private in-memory state, subscriptions and account-scoped caches on sign-out,
identity switch or revoked privileges. A device that cannot refresh authority
must not assume an old privileged role remains valid.

Match the server's required consent version to the exact reviewed local copy;
unknown versions fail closed and require reviewed text rather than recording
acceptance of a different version. `privacy-safety-v1` English copy in
SUPABASE.md is approved for development only; Urdu/production copy remains a
release gate. Consent acceptance is an explicit action through
`record_consent_acceptance`; decline cannot trigger it. Keep privacy-only phone
and case withdrawal available where the server allows, even when consent is
outdated or a lawyer is suspended; inactive-account restrictions remain.

Use typed, localized failures for validation, missing/expired session, denied
access, stale consent, conflict/already decided, network and service errors.
Do not expose raw PostgREST messages, SQL, legal descriptions, phone numbers,
case notes, tokens, coordinates or credentials in logs/UI. Treat RLS-filtered
zero rows separately from transport errors; show empty, loading, offline,
denied and retry states. Prevent duplicate submits and keep the same
idempotency key and payload across a request retry; do not claim success until
the server confirms. Mutations are online-only unless a separately approved
offline design exists.

## Reference screen and backend map

This map includes implemented entry screens and the D1 portion of Screen 16
alongside planned features. All table reads use RLS and granted columns.
`app_private` is never queried directly by Flutter.
Unlisted screens/states use the same controller and navigation rules.

| Reference frame(s) | Existing contract or required operation |
|---|---|
| 01 sign-up/sign-in | Supabase Auth approved Google/Facebook provider flows, session restore/sign-out; `get_my_account_status`; Auth trigger provisions a citizen, not an admin/lawyer. Provider setup and redirects must be verified in development. Phone OTP is deferred. |
| 02 consent | `get_my_account_status`, then explicit `record_consent_acceptance(required version)`. |
| 03 lawyer requests | Read own `consultation_requests`, `request_articles`, `notifications`; `decide_consultation_request`, `get_accepted_contact`, `withdraw_my_phone_sharing`; permitted own availability/pro-bono profile update. |
| 04 cases and 19 new case | `get_my_cases`, permitted own `case_updates`/`case_shares` reads; `create_case`, `update_case`, `advance_case_stage`, `post_case_update`, `mark_case_paid`, `withdraw_case_sharing`. Accepted-request link and explicit share choice are separate; one request can link multiple cases. |
| 05 earnings | Future lawyer-only aggregate; **no aggregate RPC exists**. PKR, Asia/Karachi calendar month and `paid_at` rules apply. Do not expose private case data to admins or fabricate aggregates. |
| 06 lawyer profile | `profiles`, `lawyer_public_profiles`, `practice_areas`, own `lawyer_practice_areas`, `lawyer_languages`, `lawyer_courts` within their grants; `get_my_contacts`, `set_my_contacts`, `set_my_lawyer_office_pin`, `get_my_lawyer_application`, `submit_lawyer_application`. Profile display name sync is server-side. |
| 07 rights | Reviewed, approved bundled content is primary offline source; optional published/reviewed `article_versions`; `question_history` only under its actual citizen/current-consent policies. Draft legal content must never be published. |
| 08 emergency | Reviewed local guidance; `get_my_contacts`/`set_my_contacts` for eligible own emergency contact; active verified `helplines`; device composer/dialer. Citizen GPS remains on-device and is never uploaded. |
| 09, 14, 15, 17 discovery, filters, portfolio | `lawyer_public_profiles`, `practice_areas`, `lawyer_practice_areas`, `lawyer_languages`, `lawyer_courts`; RLS filters listed active verified currently consented lawyers. Add `available = true` for requestable results. No unverified ratings or public case counts; city fallback without GPS. |
| 10 citizen history/case | Own `question_history`, `consultation_requests`, `request_articles`, `notifications`, explicitly shared `case_shares` and visible `case_updates`; `get_accepted_contact`, `withdraw_my_phone_sharing`. The client retains previously shared read-only history after withdrawal/suspension subject to active account and current consent. |
| 11 admin overview | Admin aggregates are **not implemented**. Do not simulate counts or attempt reads of private narratives/fees. Later governance work needs reviewed server contracts and authorization. |
| 12 license review | `admin_get_lawyer_applications`, `review_lawyer_application`; applicant `get_my_lawyer_application` and `submit_lawyer_application` support correction/resubmission. Evidence upload is not implemented/approved. |
| 13 reports/audit/content | `reports` RLS read; `admin_resolve_report`, `admin_suspend_lawyer`, `admin_reinstate_lawyer`, `admin_get_audit_events` (limit 1–100, paired cursor). Admin content editing/publishing is deferred and has no client write grant. |
| 16 citizen profile/settings | D1 implements own name and city on `profiles`, `get_my_contacts`, `set_my_contacts` and Auth sign-out. History management and persistent display preferences remain later work. Irreversible account deletion remains deferred. |
| 18 send consultation | `submit_consultation_request` with selected lawyer, purpose, description, explicit phone choice, optional article identifiers and stable UUID idempotency key; success only after confirmed RPC result. |
| 20 report lawyer | Scoped `reports` insert for the active consented citizen against a publicly visible lawyer; own report read. Admin moderation uses RPC, no automatic suspension threshold. |
| 21–25 feedback states | Presentation states around the relevant repository operations; offline rights require reviewed bundled content, request sent requires confirmed commit, and location-off must offer city/manual fallback. |

## Write boundary and unresolved contract gaps

Use RPCs for versioned consent, private contacts and office pin, credential
submission/review, request submission/decision and phone withdrawal/contact
lookup, all case create/edit/stage/update/payment/share-withdrawal operations,
admin suspension/reinstatement/report resolution and audit retrieval. These
operations require server-side ownership, validation and/or atomic transitions.
Do not issue direct writes to role, credential, request status, private case,
case share, case update or audit tables. Auth changes go through the Auth SDK.

Direct writes are allowed only through the explicitly granted columns and RLS:
own `profiles` and permitted `lawyer_public_profiles` fields; own category,
language and court links; recipient notification `read_at`; own eligible
`question_history` insert/delete; citizen report insert. Do not expand these
grants in Flutter or assume multiple direct writes are atomic. Read policies and
column grants independently; list `case_shares` is not access to private cases.

Resolve the following before the affected slice, with owner review for any
backend change. Do not silently change the approved database or requirements:

1. **Revocation discoverability:** `withdraw_case_sharing(case_id)` works for an
   active suspended lawyer or stale consent, but their `get_my_cases` and
   `case_shares` reads require verified/current-consent status. Likewise,
   `withdraw_my_phone_sharing(request_id)` can work with stale consent or
   suspension while normal request reads are restricted. After restart or cache
   clearing, the app may have no authorized way to find the IDs to revoke.
   A narrowly scoped server-side privacy-only listing contract may be needed;
   it would require separate migration/security review and approval. Do not
   retain private case details to evade RLS or claim full UI coverage now.
2. `get_my_cases()` does not return linked request/client IDs. Confirm case
   editing and selection needs against its projection. Sharing is created only
   by `create_case`; a later share/re-share action is not present. Clarify
   whether the PRD requires it before promising that UI.
3. FR-10 says every user's questions are saved, but current remote history RLS
   permits active consented **citizens** only. Offline history storage, sync,
   encryption, retention and pre-auth rights/emergency access remain decisions;
   do not claim offline persistence or silently broaden storage.
4. Admin metrics and reviewed content/helpline publishing, earnings aggregate,
   realtime delivery and local reminder scheduling are not implemented in the
   four migrations. Plan their own later stages and any separately approved
   server contract; do not introduce fake data or assume realtime is enabled.
5. The project contains no legal/helpline seeds and no production-reviewed Urdu
   consent. Social provider availability, dashboard config, redirects, Android
   callback handling and provider costs need verification; no paid services or
   phone OTP without approval. File sharing remains external only; ratings,
   voice-note storage, optional AI and irreversible deletion are deferred.
6. Development currently has no Auth users after cleanup. Real provider tests
   need isolated synthetic accounts and an explicit fixture lifecycle/cleanup
   approval; prior SQL-only fixtures did not test OAuth or app sessions.

## Proposed incremental implementation stages

Each stage starts only after owner approval of this plan and stays within its
scope. Planned paths are illustrative, not a commitment to create boilerplate.
No application changes occur in Stage A.

| Stage | Dependencies and proposed work | Acceptance and tests |
|---|---|---|
| B — safe bootstrap | Review this plan; locally retarget ignored config to the development URL and matching publishable key; add testable config validation and a single Riverpod client provider using existing entry point. | Unit tests for missing/malformed/protected targets and provider overrides; analyzer/test pass; verify no key leaks or original-project traffic. Any network check must use the development target only. |
| C — session and route gate | B; approved/configured free Auth provider and development redirects. Add auth repository/session listener, authoritative status provider, consent version state and stable GoRouter redirects; no role elevation from metadata. | Unit/widget tests for restore, sign-out, account switch, offline/error, stale consent, inactive/suspended/applicant/admin, no redirect loops; isolated real Auth integration only when fixtures/provider access are approved. |
| D — consent and applicant vertical slice | C; development-only English copy and reviewed screen frames. Implement consent, own profile/contact, applicant submission/rejection/resubmission and admin review as authorized. | Current-version/decline tests, citizen-as-applicant routing, matching verified license and admin denial; bilingual/RTL and synthetic multi-actor tests; no privileged client keys. |
| E — directory and consultation | C/D; approved directory data and categories. Implement discovery, filters, portfolio, request with stable idempotency, decision, explicit phone sharing/withdrawal and in-app notification reads. | Empty/offline/loading tests; cross-account RLS and no-phone-before-acceptance tests; suspension race and no duplicate request; verify restricted-state revocation gap resolved first. |
| F — private/shared cases | E; resolve projection and revocation discoverability gaps. Implement private case management, explicit share choice, client history, stages, safe notifications, withdrawal warning, and later device-local reminders. | Citizen cannot receive private fields, different lawyers isolated, both suspension orderings, frozen snapshot and six-stage progress; reminder permissions and device behavior tested separately. |
| G — remaining approved product slices | Separately reviewed content/provider and backend contracts. Rights/emergency, admin moderation and future earnings/governance in priority order. | Reviewed legal sources and helplines; offline/RTL/device tests; no fake aggregates; separate review for new server functionality and costs. |
| H — integration and release gates | Required earlier slices complete; approved test account lifecycle and supported Android device. | Unit, widget, actual-device integration and debug APK; cross-role privacy, session lifecycle, auth callbacks, accessibility/RTL, network failures and cleanup. Release requires legal/consent, retention, provider/cost and signing approval. |

Expected future paths include `lib/core/config/`, `lib/core/errors/`,
`lib/app/router/`, and feature-first `lib/features/auth/`, `profile/`,
`discovery/`, `requests/`, `cases/`, `admin/` with matching `test/` directories.
Reuse `AppTheme`, localization, `ProviderScope`, GoRouter and the HTML reference;
extract reusable UI only as real duplication appears. Add `integration_test`
SDK support only in its approved testing slice, not a second mocking or DI
framework by default. Update ARBs and generated localization through Flutter's
normal workflow.

## Test strategy and phase boundaries

- Unit: typed mapping and failure translation, status/consent state machine,
  account invalidation, protected target refusal, idempotency and money/time
  conversion. Fakes/provider overrides cover sign-in/expiry/error without real
  credentials or a live backend.
- Widget: approved visual frames, localization/RTL, loading/empty/error,
  consent decline/version update, applicant and suspension states, private
  fields absent, duplicate submission prevention and route redirects.
- Integration: separately approved synthetic users and ordinary authenticated
  clients only, target ref checked independently, real Auth provider and Android
  callbacks tested, cross-user access denials, refresh/reconnect and cleanup.
  Supabase pgTAP and six concurrency checks remain complementary, not proof of
  mobile app integration. Never run production tests against the original.
- At each approved slice: format changed Dart; run `flutter analyze` and
  `flutter test`, relevant focused tests and, at phase gates, Android debug build
  and physical-device integration as available. Record exact native exits and
  limitations. No new package, provider, hosted mutation or migration without
  the appropriate separate authorization.

References: [Supabase Flutter initialization](https://supabase.com/docs/reference/dart/initializing),
[Auth state events](https://supabase.com/docs/reference/dart/auth-onauthstatechange),
and [Supabase changelog](https://supabase.com/changelog.md). Installed package
versions and approved project contracts take precedence when implementing.


### 2026-12-20 discovery visual alignment follow-up

- Screen 15: the filter button opens a scrollable, dismissible sheet with existing city, maximum-fee and category filters, validation, reset and explicit apply. Cancelling discards draft edits. Experience, language, free-case, distance, ratings and saved-filter controls from the mockup are not represented as functioning controls: the current directory contract does not implement them. Distance and ranking rules remain unresolved.
- Screens 14 and 17: added the referenced Citizen navigation with Lawyers active; Rights, Emergency and History remain disabled until their routes exist. Bundled Inter, Plus Jakarta Sans and Noto Nastaliq Urdu with their OFL licenses. Portfolio displays separate experience and consultation metric cards; case counts remain hidden under the approved MVP decision.
- On the connected Android phone, an isolated offline synthetic review package (no INTERNET permission) showed the category filter apply, forward pagination from the first 20 results to synthetic result 21, the Urdu RTL dark discovery screen and Urdu dark filter sheet, and the English portfolio metrics. Screenshots are in the ignored simulated-discovery evidence directory. City and fee submission, reverse paging, the final singular wording correction, and the final metric styling in Urdu were not independently rechecked on the phone. No hosted records or existing app data were changed.
- `flutter analyze --no-pub` passed with zero issues; `flutter test --no-pub --dart-define-from-file=supabase.local.json` passed all 154 tests (exit 0). The fake-backed widget test covers fee validation, cancelled filter edits, category application, paging and Urdu RTL/dark navigation labels. No live Data API or cross-account verification was performed. Phone-sharing withdrawal discoverability, distance/ranking rules and live multi-account checks remain open. Full visual parity with every Screen 15 control is not claimed while the unsupported controls remain deferred.


### 2026-12-20 approved discovery filter implementation

- Owner approved and local UI/query now support multiple non-overlapping experience ranges (under 1, 1-4, 5-9, 10-14, 15-19, 20+), multiple languages with any-selected matching, and free-cases-only. Results remain listed and available only; no availability switch. Category, fee, name and city filters remain supported. Applying resets pagination; paging retains selected filters; reset clears them; cancelled sheet edits are discarded. English/Urdu controls are available, with RTL/dark widget coverage.
- Data adapter constructs fixed-value experience predicates and an aliased inner language match before range pagination while separately selecting all visible language rows. It uses existing public tables and RLS; no database or migration changes. Repository tests inspect generated HTTP requests and lookahead/pagination, not a real PostgREST server; live Data API semantics and multi-account behavior remain unverified.
- `flutter gen-l10n` passed; `flutter analyze --no-pub` passed with zero issues; `flutter test --no-pub test/features/discovery` passed 20 tests; the complete `flutter test --no-pub --dart-define-from-file=supabase.local.json` suite passed 159 tests. No physical-device or hosted database test was performed for these new filters.
- Fee slider is deferred pending a data-informed maximum and step. Distance remains deferred pending location source, city fallback, calculation, radius and sorting approval, with no Citizen GPS upload or storage. Ratings/ranking, phone-sharing withdrawal discoverability and live multi-account verification remain separate open items.


### 2026-12-21 Pakistan offline populated-place candidate (not app-connected)

- Prepared `content/geonames_pk_candidate/` from the GeoNames Pakistan gazetteer and alternate-name archives downloaded 2026-12-20. The versioned research snapshot contains 150,427 class-P PK records across all seven admin1 codes present in that source plus two records without admin1; its compressed size is 4,389,470 bytes (42,005,209 uncompressed). Source/download hashes, CC BY 4.0 attribution and modifications, feature-type counts and reproduction instructions are in the candidate README. This is not proof of complete Pakistan coverage or geographical accuracy.
- 11,694 records have an English-tagged source alias and 678 an Urdu-tagged source alias; 11,691 and 672 respectively have a non-historical, non-ended tagged alias. Most aliases have not received independent or expert review. Eight aliases for four design-example places were cross-checked against the source only; linguistic approval and independent coordinate validation remain outstanding. Abandoned, destroyed, neighbourhood and other source types are retained for collision detection, not approved as city centres.
- The separate Python review prototype only returns an ID for an exact, source-checked eligible alias with one matching source record; missing, unreviewed and ambiguous names return unavailable. It rejects the English Islamabad and Lahore examples because they collide in the snapshot. The prototype is not connected to the app and does not show or compute actual distances. Any future UI must show unavailable on no confident match and must never upload or store Citizen GPS.
- Local verification: four Python candidate tests passed, including unique IDs/range checks, source-alias checks and ambiguity rejection; independently regenerated gzip hash matched the candidate. Candidate text whitespace and `git diff --check` passed (Git emitted line-ending notices); all four database migration hashes matched. No Flutter tests, phone review, database writes or hosted operations were performed. Fee slider, distance architecture/rules and populated live discovery matching remain unverified/deferred.


### 2026-12-21 compact GeoNames lookup review

- Prepared a separate Python/SQLite review prototype that streams the unchanged 150,427-place snapshot into an indexed 14,065,664-byte local database; indexed name checks avoid loading the 42,005,209-byte uncompressed snapshot into app memory. No mobile memory or performance measurement has been made. The SQLite output is in ignored build/, is not bundled, and can be regenerated; the original snapshot and CC BY attribution remain unchanged.
- `COLLISIONS.md` records all 54 Islamabad and two Lahore source matches, with feature and administrative codes. Automatic lookup fails closed on any collision. A proposed explicit-ID choice requires the exact name/ID pair to appear in the four-city source-checked English/Urdu overlay; no unreviewed alias, feature rank or population automatically selects a city. The future user-selection flow and independent linguistic/geographic review remain unapproved. Missing or ambiguous input remains unavailable.
- `python content/geonames_pk_candidate/test_compact_lookup.py -v`: three tests passed for nationwide row count/index use, collisions, explicit reviewed selection, four English/Urdu pairs and unknown names. The snapshot SHA-256 remains `73b9b293500017582cf079f07bd28f084820c2763e3ecaf02c295431b5e3a26f`. No Flutter integration, Citizen GPS, hosted data, migrations or app design changed; live populated discovery matching remains unverified.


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

### Lawyer profile compatibility follow-up

The foreground office location flow now uses a one-shot Android listener below API 30 with timeout and cancellation cleanup. The debug build compiles, but the legacy native path has not been runtime-tested. Twenty-six profile, account and router fake-backed tests passed, including account-switch stale-load and partial-relationship failure checks. Flutter analysis passed. The offline Android 36 review app displayed the synthetic Urdu profile and does not include this native change. A real location fix, verified-lawyer live owner access and saves, and cross-account authorization remain unverified. A separately approved test session and plan are required for live writes. Contact replacement and relationship updates retain their concurrency and partial-success limitations. Lawyer Profile and Availability remains in progress.

The refreshed offline review APK includes the current native code and has no internet permission. The Android 36 phone showed synthetic English and Urdu profile summaries in light mode and in dark mode with larger text, with Urdu scrolling checked. No location was requested. No API 29-or-earlier device or configured emulator was available, so the legacy listener remains unverified. The latest combined profile/account/router suite passed 29 tests, including permission denial, withdrawal confirmation and uncertain contact-save coverage. Analysis and the debug build passed. A separately authorized verified-lawyer session and test plan are still needed for live owner and save checks. Concurrent contact edits and partial multi-request saves remain limitations.

The local Lawyer Profile implementation has prior fake-backed, analyzer, debug-build and synthetic Android UI evidence. Full acceptance still requires an API 29-or-earlier offline runtime check of the legacy listener, permission denial, acquisition where available, timeout and cancellation. Live owner reads, saves and cross-account denial require an owner-approved isolated-development plan, a verified-lawyer session and a second authorized identity. Capture the baseline, verify restoration and obtain cleanup approval before removing any test data. Paired-contact replacement can race concurrent edits. Profile, relationship and contact requests can partially succeed.

The earlier availability check found a connected 23129RN51X running API 36 and no configured Android emulators. Location services were enabled, but suitable conditions for a fix could not be established, so no acquisition was attempted then.

**Screen 06 device follow-up, 2026-12-21 — in progress.** The wireless 23129RN51X ran Android 16 (API 36). The installed offline review APK matched the local build by SHA-256. It uses a synthetic verified-lawyer account, the current native location handler and no internet permission. One foreground request with “Only this time” permission received a genuine GPS fix in 18.6 seconds. Android removed the registration immediately after delivery. The first check stopped at the Urdu coordinate confirmation.

**Acquisition and cancellation passed on API 36.** On resuming, tapping Cancel once in the same dialog returned to the Urdu profile. The coordinates disappeared, “Share office location” was available again and no withdrawal action appeared. Cancel returns false before the controller can save the pin. No pin was saved or shared and no second location request was made. The development app and its data were untouched. `emulator -list-avds` exited 0 with no configured devices. API 29-or-earlier runtime verification and authorized live owner and cross-account checks remain blocked. No source changes, repeat automated tests or builds were needed.

**Local SDK inventory, 2026-12-21.** Both the project SDK and the user-local SDK had zero installed system-image packages, no `system-images` directory and no `system.img` files. Both `emulator -list-avds` commands returned exit 0 and zero AVDs. The legacy listener still requires a physical API 29-or-earlier device or an existing compatible AVD. Screen 06 remains **in progress**.

### Screen 20 report implementation in progress

An initial local report form, route and Citizen-scoped RLS insert adapter have been added. A local marker is written before insertion to prevent a blind repeat after navigation or restart while local storage remains intact. Without a client-supplied idempotency key, the server's own-report read cannot conclusively attribute a matching record to an uncertain attempt. The marker cannot guarantee deduplication across devices, app data removal or concurrent instances. It conservatively blocks subsequent reports for that lawyer and needs a reviewed recovery design. The increment is unverified and incomplete.

Initial verified-lawyer request and case lists and accept/decline actions are implemented locally. Decisions explicitly send false for phone sharing. Request creation, case create/edit/progress and client history remain unimplemented. Sharing controls remain gated by the withdrawal-discoverability problem. All new code, design, localization and accessibility await testing and device review. No hosted operations were performed.

Subsequent unverified work adds a request form using the existing idempotent RPC with Citizen phone sharing fixed off, and an initial owner-scoped history list for questions, requests and shared-case summaries. The request's local attempt marker conservatively prevents subsequent attempts to the same lawyer, so reconciliation and repeat-request behavior remain unfinished. History does not yet include shared updates. Case create/edit/progress actions remain unimplemented. Sharing controls remain blocked by withdrawal discoverability. No hosted writes or verification were performed.

The next unverified increment reuses the retained request idempotency key after an uncertain attempt and reconciles an exact owner/key match using existing RLS. A confirmed response or matched row clears the marker; a missing row is not treated as proof of failure. The user must re-enter the purpose and description for replay because narrative text is not persisted locally. If the original row exists, the RPC rejects changed parameters; if it did not commit, it cannot verify the earlier input. Shared-case history now includes hearing, withdrawal state and visible updates. Case creation and editing remain unimplemented. Stage advancement stays gated because it also updates active shared snapshots, and a client read followed by an RPC is not an atomic no-share guarantee. No new tests, build, analyzer or device checks were run.

### Screen 06 live-test draft

**Owner approved the three specified test writes and confirmed two synthetic verified-lawyer identities are available.** Their authenticated sessions and the required baseline have not yet been established. No live steps have run. Limit execution to isolated development project `haqsathi-app` (`sobgiohswfmnifhkynbu`). Confirm the target independently before signing in. Cleanup requires a separate decision.

Session preparation found one wireless phone and the expected development URL in local configuration. The attempt to bring the development app forward timed out and its session state could not be established. The installed app's environment, both identities and the baseline remain unverified. No hosted write was attempted.

A subsequent check brought the development package forward on Android 36, but the installed APK hash differed from the current local debug APK and the accessibility screen tree was unavailable. The installed build-time target and session remain unverified. No baseline or hosted writes were attempted.

**Android support.** The current debug merged manifest declares minSdk 24 and the Gradle configuration uses `flutter.minSdkVersion`. The PRD requires a mid-range Android phone but specifies no numeric minimum. API 24–29 is therefore included in the current build range. The pre-30 listener remains blocked on a device or configured emulator in that range.

**Approval request.** With two independently authorized synthetic verified-lawyer identities available, approve A's temporary `office_hours` update from NULL to `Screen 06 test hours`, its restoration to NULL, and B's same-value NULL update attempt filtered to A as an authorization-denial probe. Save resends all ten editable profile fields and advances `updated_at`; verify the complete baseline, recheck the marker before restoration and independently compare both identities afterwards. If the denial probe unexpectedly succeeds, even its same-value update can advance the timestamp. Stop on uncertainty. Any cleanup, including deletion of accounts, records or audit events, needs a separate exact inventory and approval.

1. **Identities.** A is a synthetic applicant already approved as a verified lawyer. B is an unrelated, independently authorized synthetic verified lawyer so the same role can exercise the ownership boundary. Use separate, ordinary authenticated clients with their own sessions. Exclude the existing development Citizen and installed session. Do not provision users, change roles, accept consent, submit applications or use privileged clients for these checks.
2. **Baseline and owner reads.** For each session, verify the expected distinct user, active lawyer role, verified status and current consent through Auth and `get_my_account_status()`. Compare Screen 06 with fresh owner-filtered Data API reads of `profiles`, `lawyer_public_profiles`, languages, courts and practice areas. Check each caller's `get_my_lawyer_application()` and `get_my_contacts()` against distinguishable synthetic fixtures. Keep an access-controlled baseline of the editable fields, availability and free-case flags, listing and pin status, timestamps, relationship sets, both contacts and scoped record counts. Record only labels and outcomes in the project notes. Require no concurrent edits and an unchanged round trip for untouched fields.
3. **Reversible owner save.** Require A's office hours to be NULL. Change only `office_hours` to `Screen 06 test hours` in A's profile. The marker may be publicly visible on a listed synthetic profile. Require one returned owner row, reload Screen 06 and independently reread A through the Data API. Verify only the marker and A's profile timestamp changed and B is unchanged. Preserve availability, free-case status, relationships, contacts and pin. No location or pin RPC is needed.
4. **Restoration.** Immediately recheck A's identity, marker and expected row version before clearing office hours through the same owner flow. Confirm NULL after reload and a separate read. Compare both baselines, including all ten fields resent by Save. A's `updated_at` may advance on both saves. Do not backdate it. Test denial only after restoration is confirmed.
5. **Cross-account denial.** B's read of A's private `profiles` row must return zero rows or an authorization denial. The two caller-only RPCs must return B's own data. Listed public fields and directory relationships can legitimately be visible. With B's authenticated Data API client, attempt one update filtered to A's exact `user_id`, sending the existing NULL office hours and requesting returned IDs. Require a specific authorization denial or zero affected rows, then independently verify both profiles and timestamps are unchanged. A transport failure or expired session proves nothing. A successful same-value update is a failure. Suspension and non-lawyer restrictions require separately authorized, already restricted fixtures and remain unverified.
6. **Stop conditions.** Stop on any wrong identity, drift, unexpected access, timeout or uncertain save. Reconcile through fresh read-only checks before further action. Never retry blindly or overwrite another edit. The profile, relationships and contacts commit separately and can partially succeed. Contact replacement can race and replaces both numbers. This draft keeps contacts and relationships read-only and does not validate their live writes.
7. **Cleanup inventory.** Expect zero new application rows and zero deletions. Compare pre/post counts and identify any differences by owner, table, exact row key, dependency and expected action in a private inventory. Include Auth/session changes, profiles, roles, consent, contacts, credentials, directory relationships, notifications and audit events where applicable. Preserve existing accounts, sessions and audit history. Report unexpected residuals and obtain separate owner approval for the exact inventory before any cleanup.
