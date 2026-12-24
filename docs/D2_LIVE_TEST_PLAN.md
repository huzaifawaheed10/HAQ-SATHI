# Stage D2 live applicant and administrator test proposal

## Database-only alternative without Google identities

Owner-approved execution on 2026-12-20: the focused
`supabase/tests/d2_application_rollback_test.sql` finished with psql exit 0,
35 passing assertions and no failures. Independent before/after inventories of
all 22 application tables, auth.users and the consent-function definition
matched; no persistent fixtures were detected. A preceding 33-assertion run
also passed and had its rollback verified before two isolation checks were added.
Evidence is stored locally under ignored `supabase/.temp/`. These SQL checks use
simulated claims and do not establish real Google login, JWT validation, Data
API, phone UI or concurrency behavior. The Google-based multi-account plan
below remains blocked on suitable identities.

The existing `supabase/tests/core_rls_workflows_test.sql` demonstrates synthetic
Auth rows, a transaction-local administrator bootstrap and `authenticated`
role/JWT-subject switching inside one rollback-wrapped pgTAP transaction. It
covers applicant consent, pending status, rejection, corrected resubmission,
approval and several isolation rules. Its historical 212-assertion run passed
on the then-empty development database; that is not a new D2 run.

A focused, reviewed D2-only transaction could use separate synthetic Auth
rows and exercise the deployed RLS and RPC rules without OAuth or provider
changes. Assert fixture IDs and synthetic values are unused before writing,
scope all assertions to them, use `ON_ERROR_STOP`, end in `ROLLBACK`, and check
the existing account and affected table baselines independently afterwards.
Disconnection before commit normally rolls back; stop and investigate if the
transaction outcome is uncertain. This validates database behavior using
simulated JWT claims, not Google authentication, real JWT verification, the Data
API, the phone UI or cross-session concurrency. Keep the current account out of
fixture actions. No persistent cleanup should be needed after confirmed rollback;
any unexpected persistent records require an exact inventory and separate owner
approval before removal.

Do not blindly rerun the broad existing suite: it also replaces the consent
function temporarily in the transaction and has assumptions from its former
empty baseline. A focused test should avoid that replacement and unrelated
fixtures. On 2026-12-20 a read-only check found pgTAP installed, the historical
fixture IDs unused, and one existing Auth user. No SQL test was run or fixture
created during this investigation.

Status: the owner authorized synthetic provisioning and planned test writes;
Google-based execution is blocked until three suitable owner-controlled Google
identities are available. The SQL fixtures above were rolled back.
Cleanup, including synthetic audit-event deletion, requires separate approval
after an exact inventory. Target only isolated
development project `sobgiohswfmnifhkynbu`. The existing development Citizen
and its account, contact, consent and application records are outside scope.

## Fixtures and prerequisites

Use three separate synthetic identities: applicant A, unrelated Citizen B and
administrator C. Each must have a distinct owner-controlled Google test
identity, with no personal data. Verify provider test-user availability, signup
settings, consent and free-tier limits before execution. If
three suitable identities are unavailable, stop; do not reuse the existing
development Citizen. Confirm the development project, tenant, TLS and current
four migration versions independently. Keep UUID-to-test-label mappings in a
private ignored local file, never in the repository or logs. Before writes,
record a read-only count and scoped inventory of existing users and dependent
records, plus application audit counts and the existing account's baseline.

After authorized identity creation, verify each Auth user maps to its
own bootstrapped `profiles`, `app_private.account_roles` and
`app_private.user_contacts` row. Accept the current development consent
explicitly for A, B and C. Only a trusted operator may provision C as an admin,
with a single identity-scoped guarded update and verification. Never select an
admin role in the client. Keep credentials and tokens out of evidence.

The admin review UI is not implemented. Exercise `review_lawyer_application`
through an authenticated synthetic admin session or a reviewed SQL harness
that sets the JWT subject and `authenticated` role in a transaction. If a SQL
harness is used, record that it verifies the database contract, not a live
admin UI or mobile OAuth session. Recheck current consent and account status.

## Proposed execution

1. Sign in as A, confirm active Citizen/current consent and no application.
   Enter synthetic unique license and bar council, submit once in the app, and
   independently verify pending status, Citizen role and unlisted profile.
   Test duplicate submission and unauthorized direct role changes as separate
   negative checks. No success is claimed until the server confirms.
2. Sign in as B. Confirm B cannot read or edit A's profile, private contacts or
   application and cannot review A's application. Verify that B's own view
   contains no A data. Use only separately authenticated identities; owner SQL
   alone is not an RLS test.
3. As C, reject A with a synthetic reason via the approved admin RPC. Verify
   one rejection notification and the corresponding audit event, A's Citizen
   role and the server reason. As A, refresh the app and verify rejection,
   correction of credentials and explicit resubmission to pending. Confirm the
   submitted values and cleared old rejection reason in a scoped read-only
   check. Test denied access for stale consent or inactive accounts only with
   separately approved synthetic status/consent operations.
4. As C, approve A's resubmission using the matching license. Verify the role,
   verified credential, listing, notification and audit record. Check that the
   applicant cannot self-approve or access admin actions. Verify transitions in
   the app where implemented. A verified lawyer workspace and admin UI remain
   outside D2. Avoid creating requests, cases, contacts or unrelated records.

Capture only redacted state, counts, SQLSTATE and native exit codes. Do not
capture names, emails, UUIDs, license values, tokens or callback URLs in
reports. A timeout or lost response may mean a committed write: stop, inspect
the exact fixture state read-only and obtain review before retrying.

## Expected data and cleanup preparation

Auth may create identities, sessions, refresh and platform audit records.
Bootstrap adds profiles, roles and private contact rows. Consent adds receipts.
Submission adds a credential row and lawyer public profile. Each admin decision
adds a notification and an application audit event. Other Auth/platform rows
may be generated by real sign-in; inventory actual dependencies and generated
IDs after testing rather than assuming fixed counts. Confirm no application
case, request, report, contact sharing or unrelated user data was created.

Cleanup is a separate approval step. Prepare a new guard for the exact A/B/C
identifiers and actual generated notification and audit IDs. Take a fresh
read-only dependency inventory, compare it with the pretest baseline, and stop
on any unrecorded dependency or unrelated change. Explicitly account for
`reviewed_by` and `actor_id` foreign keys, immutable consent receipts, role,
credential, notification, public-profile and Auth dependencies. Propose the
necessary deletion order and verify that the intended operator can perform it
without altering policies. Do not reuse the old concurrency cleanup script,
remove platform migration rows, reset the project or touch the existing user.
Audit deletion and any irreversible Auth deletion require explicit approval.
If retention or foreign-key dependencies prevent safe cleanup, leave fixtures
in place and report the blocker. After a separately approved atomic cleanup,
compare exact-scoped counts and the preserved existing account and platform
baseline, and record actual results without claiming success in advance.
