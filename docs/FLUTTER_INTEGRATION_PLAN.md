# Flutter–Supabase integration plan

Status: Stages A, B, C1 and C2 accepted. Stage C3 entry, status and consent
screens are implemented for owner review; subsequent stages require approval.
Database foundation is complete for development purposes on
`haqsathi-app` (`sobgiohswfmnifhkynbu`). Hosted provider changes and migrations
require separate approval.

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
consent, a license and a bar council. An authorized admin decides approval.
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

These are **planned** reference frames, not existing Flutter screens. All reads
use RLS and granted columns. `app_private` is never queried directly by Flutter.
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
| 16 citizen profile/settings | Own `profiles` permitted columns; own contact RPCs; eligible `question_history` reads/deletes; Auth sign-out. Theme/text-size persistence needs an approved suitable local approach; irreversible account deletion remains deferred. |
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
