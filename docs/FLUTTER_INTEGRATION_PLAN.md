# Flutter–Supabase integration plan

Status: Stages A and B accepted. Stage C1 implements the offline-tested OAuth
authentication foundation; C2 route guards and C3 screens require separate
approval. Database foundation is complete for development purposes on
`haqsathi-app` (`sobgiohswfmnifhkynbu`). Hosted provider changes and migrations
require separate approval.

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
