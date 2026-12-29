# Supabase backend specification

Confirmed platform: Supabase/PostgreSQL. Four migrations were deployed and tested in the isolated development project `sobgiohswfmnifhkynbu`; the owner accepted the database foundation. The protected original project remains untouched by the current integration work. The development client configuration uses its matching publishable key. Do not use real legal cases or user records in fixtures.

## Setup and authentication
Use separate local/staging and production projects where plan permits; verify current quotas, pause behavior, auth provider costs and SMS pricing on official Supabase docs before provisioning. Use Supabase Auth for Google, Facebook and phone OTP as approved; configure redirect URLs, Android deep links and provider credentials in dashboard. Phone OTP requires provider configuration and may incur costs; propose email OTP or another approved fallback if necessary. Do not simulate verification or silently replace auth methods. Use publishable key and project URL via build configuration; client keys are public identifiers, not authorization. Never ship secret/service-role keys, database passwords or OAuth secrets. Provision admins through trusted operator workflow, never signup metadata. Session restoration must recheck authoritative role/status; sign-out clears local private cache. Account deletion needs a trusted workflow and approved retention rules; do not promise deletion before implemented.

## Relational schema (development)
Generated user and transaction IDs are UUIDs. `practice_areas.id` is the sole bigint identity lookup key; `article_versions` uses `(article_no, version)`. Auth-linked fields are UUIDs. All foreign keys declare deletion behavior: Auth and case history use `RESTRICT`; lawyer profile category/language/court joins cascade only with their parent profile; lookup catalog references restrict deletion. All times use `timestamptz`; server timestamps are not client-supplied. Monetary amounts are bigint paisa, PKR only. Never store citizen GPS in the database, logs or telemetry. Public and private data remain in separate tables because RLS filters rows, not sensitive columns.

| Table | Fields and relationships | Constraints / access |
|---|---|---|
| public.profiles | user_id PK FK auth.users, display_name text nullable, city text nullable, locale text, updated_at | canonical display name; active account with current consent may update approved columns; display name syncs to lawyer public profile |
| public.consent_acceptances | user_id + consent_version composite PK, accepted_at server timestamp | owner read; only `record_consent_acceptance` can insert the exact current version (`privacy-safety-v1` in this draft); receipts are immutable to clients |
| app_private.account_roles | user_id PK FK auth.users, role enum citizen/lawyer/admin, is_active bool | not API-exposed; no client table grants; defaults to citizen on Auth signup; admin provisioning is operator-only |
| app_private.user_contacts | user_id PK FK auth.users, phone text nullable, emergency_phone text nullable | not API-exposed; owner-only read/write RPCs; accepted contact RPC never returns emergency phone |
| public.lawyer_public_profiles | user_id PK FK auth.users, display_name, bio, city, experience_years, consultation_fee_paisa bigint, available, accepts_pro_bono, education, office_address/hours, case_highlights, office coordinates, office_pin_shared_at, is_listed, rating_count, rating_sum, generated rating_average, cases_handled | public only while listed, active, verified and currently consented; owner edits allowed columns; listing is admin-controlled; pin coordinates require explicit share RPC and timestamp; the ratings and the number of cases are written by triggers only |
| app_private.lawyer_credentials | lawyer_user_id PK FK auth.users, submitted_license, bar_council, verified_license nullable, status pending/verified/rejected/suspended, rejection_reason, suspension_reason, reviewed_by, reviewed_at, bar_card_path nullable | not API-exposed; applicant/admin RPC access; verification must match submitted license; normalized active submitted-license uniqueness; the photo of the bar card is in the private bucket `bar-cards` |
| public.practice_areas | bigint identity PK, name_en text, name_ur text | read active catalog; catalog writes are not granted to clients |
| public.lawyer_practice_areas | lawyer_user_id FK lawyer_public_profiles, practice_area_id FK practice_areas, composite PK | owner edits; public verified projection only |
| public.lawyer_languages | lawyer_user_id FK lawyer_public_profiles, language_code text, composite PK | owner edits; approved language codes |
| public.lawyer_courts | lawyer_user_id FK lawyer_public_profiles, court_name text, composite PK | owner edits |
| public.consultation_requests | UUID id, citizen_id/lawyer_id FK auth.users, purpose, description, citizen_shares_phone_if_accepted, citizen_shares_phone, lawyer_shares_phone, status sent/accepted/declined/cancelled, decided_at, accepted_at, idempotency_key; unique `(citizen_id, idempotency_key)` | participants read; submission and one-time decisions through RPCs; a phone is returned only after acceptance and its owner’s explicit per-request choice |
| public.request_articles | request_id FK consultation_requests + article_no composite PK | participants read; inserted atomically by request RPC |
| app_private.cases | UUID id, lawyer_id, accepted_request_id, selected_citizen_id, title, court, case_type, stage, generated progress_percent, hearing_at, closed_at | lawyer-only; optional link must match the same lawyer and citizen on an accepted request; link alone does not share; `create_case` requires a separate explicit sharing choice and current client consent |
| app_private.case_private | case_id PK FK cases, client_name, notes, reminder_minutes, fee_amount_paisa bigint, payment_status, paid_at | lawyer only through scoped RPC; free requires zero fee, paid requires positive fee and timestamp; no payment processing |
| public.case_shares | case_id PK, lawyer_user_id, citizen_id, title, court, stage, generated progress_percent, hearing_at, shared_at | composite FK ties both participants to the private case; selected client gets read-only history with current consent, including after lawyer suspension; no notes, fees, private client name or reminders |
| public.case_updates | UUID id, case_id, lawyer_user_id, body, visible_to_client, posted_at | composite FK binds updates to assigned lawyer; active verified lawyer reads/writes through guarded RPCs; selected client sees explicitly visible rows only |
| public.case_voice_notes (2026-12-28) | case_id PK, lawyer_user_id, object_path, seconds 1 to 60, visible_to_client, added_at | one note for each case; the lawyer writes it through RPCs; the client of a shared case can hear it when it is visible; it goes with the case |
| public.lawyer_ratings (2026-12-28) | `(citizen_id, lawyer_id)` PK, stars 1 to 5, rated_at | a citizen sees only their own; `rate_lawyer` accepts one rating, after that lawyer accepted a request; deleted with either account |
| public.notifications | id PK, recipient_id, kind, related_id, created_at, read_at | recipient reads and marks read; trusted RPC inserts; payload contains no private narrative |
| public.question_history | id PK, citizen_id, question, matched_article_nos, created_at | owner-only; the app saves a question here for a signed-in citizen, with an id that it chose, so that a question sent twice is saved once, and "Delete my history" deletes all of them; at most 100 a day; used again since 2026-12-28 |
| public.article_versions | `(article_no, version)` composite PK, title, official_text, summaries, keywords, source, reviewer, status and timestamps | anonymous/authenticated read only when published and reviewed; admin write controls deferred; no content rows seeded by these migrations |
| public.article_reviews (2026-12-28) | article_no PK, reviewer_name, reviewed_on, text_hash (SHA-256), recorded_at | everyone reads; an admin records a review; it counts only while the text in the app has the same hash |
| public.helplines | id PK, names, notes, phone, jurisdiction, source_url, verified_at, active | public read only active verified rows; an admin adds, changes and removes them through audited RPCs |
| public.reports | UUID id, reporter_id/lawyer_id, reason, details, status open/dismissed/action_taken, resolution metadata | reporter reads own submissions; admin reads and resolves through RPC; suspension and report resolution are atomic and audited; accused cannot see reporter details |
| app_private.audit_events | id PK, actor_id FK auth.users, action, target_type, target_id, occurred_at, reason | not API-exposed; append-only trusted writes; admin read through RPC; no secrets or case contents |
| app_private.question_counts, app_private.article_searches (2026-12-28) | one number for each day, and one for each article and day | not API-exposed; no account, no time and no question; a trigger counts each saved question and the articles that it matched; `admin_get_searched_articles` returns the ten most searched of the last 30 days with at least five searches |

Public directory projection returns only approved verified and active lawyer fields (display name, city, practice areas, courts, languages, experience, fee, availability, office details/consented pin, reviewed public highlights). No personal phone or credentials evidence. Use secure projection with explicit grants and tests; avoid owner-bypass views. Counts and ratings are never invented: a rating comes only from `lawyer_ratings`, and "Cases handled" is the number of cases that the lawyer keeps in HaqSathi.

## Authorization and operations
Enable RLS on every exposed table and restrict grants to least privilege. Anonymous access only reviewed public content if approved. Default deny; policies for select/insert/update/delete with both USING and WITH CHECK as applicable; ownership checks use auth.uid() and trusted role state, not editable user metadata. Column grants or narrowly scoped RPCs prevent changing role, status, owner, recipient, reviewer, price ownership and audit fields. Revoke default PUBLIC execute on privileged functions; use invoker by default; if definer required, fixed search_path, explicit qualified objects and authorization, narrow grants, no dynamic SQL. Test with ordinary authenticated roles, not service role.

### Development RLS and grant matrix

The four ordered migrations under `supabase/migrations/` implement this matrix in the isolated development project. Every application table has RLS enabled; `app_private` is not an API-exposed schema and its tables receive no direct client grants. Public/private data is separated by table and RPC return shape, not by UI filtering. The former monolithic workflow migration is superseded by focused auth/directory, request/case, and moderation/audit files.

| Principal | Allowed data and operations | Explicitly denied |
|---|---|---|
| `anon` | Read the practice areas; read published-and-reviewed articles; read active verified helplines | Lawyer list and lawyer profiles (since 2026-12-24), profiles, contacts, credentials, requests, cases, histories, reports, notifications, audit data, all writes and private RPCs |
| Active Citizen with current consent | Read/update own permitted profile columns; accept/read own consent; manage own contacts through RPC; read/create own requests; read only case projections explicitly shared with them; manage own question history; submit/read own reports; accepted-contact RPC returns only the counterpart phone after acceptance and that phone owner’s per-request consent | Role changes; other profiles/history/reports; credentials; private case notes, client names, fees and reminders; emergency contact disclosure; direct request decisions/status edits; unshared case data |
| Pending/rejected Lawyer applicant | Read own application status and rejection reason; edit own non-sensitive draft profile and categories; submit or resubmit through RPC | Public listing, requests, verified lawyer privileges, case access, direct credential writes or approval |
| Active verified Lawyer with current consent | Read/update own permitted public profile; view assigned requests; accept/decline once through RPC with an explicit phone-sharing choice; reveal counterpart phone only after accepted request and each owner’s choice; read/write own cases and private details through RPC; create a client projection only for own accepted request with explicit share choice and current client consent; read/write own updates; record fee-paid status | Other lawyers’ requests/cases/fees; client contacts outside accepted consent; direct status/role/listing changes; private client notes or fees exposed to client; any case/request mutation while inactive or suspended |
| Inactive account | Read own account status; an active client with current consent retains the previously shared case projection | No public discovery or mutations; a deactivated lawyer cannot withdraw sharing or access/mutate private case data |
| Suspended lawyer with active account | Read own account/application status; may revoke future case sharing as a privacy-only action; client retains read-only history | No public discovery, new requests, private case access or case edits; cannot reveal phone numbers |
| Admin with current consent | Read verification queue/submissions and audit metadata through admin RPC; approve/reject pending applications with reason; resolve reports; suspend and manually reinstate verified lawyers with an explicit relisting choice | Signup-based/admin self-promotion; applicant self-approval; private citizen contacts, case notes or fees; arbitrary client table writes |

Table policies apply these boundaries at row level, while column grants and RPC-only writes prevent changing role, listing, credential status, request status, notification recipient, report resolution fields, fees after payment, and audit fields. All `SECURITY DEFINER` functions use an empty fixed `search_path`, qualified objects, explicit authorization, row locks where competing transitions matter, and narrow `EXECUTE` grants. The Auth trigger and idempotent backfill provision existing/unprovisioned Auth IDs as citizens and ignore user metadata. Admin accounts are provisioned out-of-band; no client RPC can create an admin.

The target-account helper `app_private.is_active_contact_account(uuid)` is internal and has no client `EXECUTE` grant. RLS calls the self-scoped `app_private.has_active_contact_account()` instead. `is_publicly_visible_lawyer(uuid)` is the only intentionally public target-ID predicate and returns an eligibility boolean only.

### Approved product decisions and database impact

- **Consent renewal:** `privacy-safety-v1` is approved for development testing only. `current_consent_version()` is a centralized database predicate and acceptance receipts retain the accepted version/time. A future version change must be a reviewed migration; old receipts remain immutable, and all consent-gated operations/public discovery are blocked until the account accepts the new version. The copy below is not approved for production; review an Urdu localization before bilingual release.
- **Suspension:** a verified lawyer’s pending `sent` consultations become `cancelled` atomically with the suspension and receive one in-app `consultation_cancelled` notification. Accepted/declined requests are preserved. The migration uses the same credentials -> account-role -> request lock order for submission, decisions and suspension. Reinstatement is a separate admin RPC with an audit event and an explicit relisting choice; cancellation is never reversed.
- **Phone sharing withdrawal:** either participant may withdraw only their own phone-sharing choice for a `sent` or `accepted` request. The RPC disables future contact lookups and records a server timestamp; it remains available if the account is suspended or its consent version is outdated. It cannot retract a number previously seen or copied.
- **Ending an accepted request (2026-12-24):** either participant may end an accepted request that has no case, with `end_consultation_request`. It becomes `cancelled`, both phone-sharing choices are switched off in the same statement, and the other participant gets a notification row. Like the withdrawal of phone sharing, it needs no current consent. A request with a case ends when its last case is closed.
- **Case sharing withdrawal:** an owning lawyer whose account remains active may revoke future case projection updates during suspension or outdated consent; deactivated accounts cannot act. The RPC locks credentials then account role, permits only verified or suspended lawyer credentials, changes only share state and notification, and returns only the withdrawal timestamp. It grants no private case access. The last projection and already-visible updates remain read-only to the selected client; future case edits do not update that snapshot. Before confirming, the UI must warn that prior history remains and may have been copied.
- **Case cardinality:** preserve 0..N cases linked to one accepted request; there is no uniqueness constraint on `accepted_request_id`.
- **Earnings:** amounts remain integer paisa (PKR); future monthly aggregation uses Asia/Karachi calendar boundaries and payment dates (`paid_at`). No earnings RPC or dashboard aggregation is part of this phase.
- **Public count and reports:** since 2026-12-28 the profile shows how many cases the lawyer keeps in HaqSathi, without anything about them. A lawyer whom three or more people reported is flagged for the administrators. Report resolution remains manual; nothing suspends an account by itself.
- **Phone OTP:** defer production phone OTP until provider availability, country coverage, rate limits and cost are confirmed. Keep SMS disabled.
- **Retention:** irreversible account deletion remains deferred. The existing `ON DELETE RESTRICT` policy remains until retention periods, legal-hold rules and license-data treatment are approved. No deletion endpoint is drafted.
- **Unchanged approved boundaries:** no citizen GPS storage, no case-note/fee/reminder exposure, no automatic share from request linking, no unreviewed legal content, AI or paid service.

### Consent text approved for development testing

**Version:** `privacy-safety-v1`\
**Status:** Approved for development testing only; not approved for production. Urdu localization is pending review.

> **Privacy & Safety — HaqSathi**
>
> HaqSathi provides general legal information, not legal advice. It does not replace advice from a lawyer.
>
> We review the bar and licence credentials submitted by lawyers before displaying “Verified”. This review does not guarantee a lawyer’s advice, conduct, availability or case outcome.
>
> We do not store or upload citizens’ GPS coordinates. If you choose nearby discovery, your device uses your location for that action. No location is sent automatically. A lawyer’s office pin is displayed only if that lawyer separately chooses to share it.
>
> Your phone number is available in HaqSathi only after a consultation is accepted and you separately choose to share it. You may withdraw that permission to block future in-app access. The other person may already have seen or copied your number.
>
> A lawyer may share a case only with its selected client and through a separate choice. The client sees only the shared case details and updates. Private notes, fees, reminders and internal client details remain private. The lawyer may stop future sharing; the client keeps history already shared and may have saved or copied it.
>
> We record the consent version and time. When the required consent changes, you must accept the new version before using features that require consent. You may decline; consent-gated account, request, contact and case-sharing features will be unavailable.

**Buttons:** `Accept and continue` / `Decline`.<br>
**Case withdrawal confirmation:** “Stop sharing this case? The client will keep the history and updates already shared and may have saved or copied them. No future case changes or updates will be shared.”<br>
**Phone withdrawal confirmation:** “This blocks future in-app access to your number. It cannot remove a number the other person already saw or copied.”

### Remaining release decisions

- The English consent text is approved for development testing only. Production use still requires reviewed English/Urdu copy and localization; the database version string remains `privacy-safety-v1` unless approved text changes before first deployment.
- The English source text above is approved for development testing only; its Urdu localization needs a reviewed equivalent before bilingual release.
- Approved withdrawal behavior: active lawyer accounts may revoke sharing during suspension or outdated consent; deactivated accounts remain blocked, and no private case access is granted.
- Approve account retention periods, legal-hold exceptions and deletion scope before any irreversible deletion workflow.
- Confirm social-auth provider configuration and costs. Phone OTP remains deferred. No SMS provider is enabled.
- Approve official legal sources, qualified reviewers and helpline numbers before content release.
- Optional AI and unreviewed legal content remain deferred.

### PRD alignment and phase boundaries

- The database foundation supports account/consent records, lawyer review, discovery filters, requests, accepted-contact checks, private/shared cases, stage tracking, fee status, reports and moderation audit.
- FR-22 reminder delivery is a device-local Flutter responsibility; the database only stores the hearing time and private reminder offset. FR-24 has notification rows but no push delivery or realtime publication configuration.
- FR-25 earnings aggregates are not implemented. The fee/status fields are sufficient for a later lawyer-only aggregate RPC once the period and calculation rules above are approved.
- Admins have no direct citizen case or contact access. The figures for FR-37 and the helplines and article reviews of FR-39 come from their own admin RPCs.
- AI and unreviewed legal content remain deferred by the owner's decisions. Migrations seed no legal text, lawyer profile, or public metric. The two helplines of the design, 1099 and 15, are seeded with their official sources.
- FR-1 phone and social provider setup remains a deployment prerequisite. The local config keeps SMS disabled. Do not treat that as permission to drop the phone option or enable a paid provider; approve the provider or fallback first.

### Development database deployment status

1. Before deployment, the owner confirmed `haqsathi-app` / `sobgiohswfmnifhkynbu` was the empty, disposable Free development project with no application tables or real users and zero remote migration records. The explicit-ref dry run listed the four local migrations below.
2. The owner now reports that all four migrations were applied successfully; the CLI returned `Finished supabase db push` without reported errors. Codex did not execute the push. The protected original `qhcritemlfkjzujqcqij` must remain untouched.
3. The deployment checkpoint did not include the resulting `migration list` or `db lint` output. Do not infer those checks passed from the push message. The owner should provide sanitized output from `npx supabase migration list --remote=sobgiohswfmnifhkynbu` and `npx supabase db lint --remote=sobgiohswfmnifhkynbu --schema public,app_private --fail-on error` for review.
4. Do not redeploy or use `migration repair`. Keep `app_private` absent from the exposed Data API schemas. Deployment output, remote history, lint output and live schema inventory are distinct checks.
5. Use the approved English consent only for development testing. Review Urdu localization and production consent/version before release; leave paid providers disabled without cost approval.

| Operation | Authorization and invariants |
|---|---|
| register/backfill | Auth trigger plus idempotent backfill creates missing citizen role/profile/contact rows; signup metadata cannot choose a role |
| accept consent | active account only; exact current version through RPC; immutable receipt |
| submit/resubmit credentials | active, consented citizen; rejected applicant may edit and correct before resubmitting; no direct verified status changes |
| review/suspend/reinstate lawyer | active consented admin; license must match normalized submission; approve/reject/suspend/reinstate is audited; suspension cancels pending requests with in-app notifications, switches phone sharing off for good on every accepted request (2026-12-24), and blocks discovery/case mutation; reinstatement requires admin review and an explicit relisting choice; existing client projection remains read-only |
| send request | active consented citizen, currently consented verified/listed/available lawyer, valid purpose/description; idempotent; article IDs optional; phone remains undisclosed |
| decide request | assigned active lawyer, sent -> accepted/declined exactly once; suspension cancels still-sent requests and notifies; account-state/request locks serialize races |
| accepted contact | participant only, accepted request and both owners’ current explicit choices; return only counterpart contact; owner-only withdrawal blocks future lookups; no emergency contact or bulk listing |
| save case / share | active consented verified lawyer; optional accepted request belonging to same lawyer; link does not share; explicit choice plus current client consent creates the projection; private and shared writes are atomic; multiple cases may link to one request |
| withdraw case sharing | owning active account with verified or suspended lawyer credentials; consent freshness is not required; deactivated accounts are denied; set `withdrawn_at`, notify client, freeze projection and preserve history; return no private case fields |
| post update / advance stage | owning lawyer, serialized against suspension, validate stage transition and explicit visibility; after share withdrawal private case changes do not update the client snapshot; closed sets `closed_at` |
| mark paid | owning lawyer, valid status and amount, consistent paid_at; no payment processing |
| submit report / resolve | active consented citizen reports a listed lawyer; admin dismisses or resolves with suspension and audit; three different people make a red flag, never a suspension |
| review content | an admin records the actual reviewer and date for the text with this hash; a changed text is a draft again |
| voice note | the assigned lawyer uploads the file, then saves it for the case with its length; the answer names the old file, which the app deletes; the client gets one notice while it is unread |
| bar card | the applicant uploads the photo, then sends it with the application; only the applicant and admins can open it |
| delete the account | refused for the only administrator, then while the account still has files in a bucket; the app deletes them after that answer and asks again |
| analytics | lawyer aggregate only own fees/cases; admin counts only, no private narratives or fees; counts from authoritative records |

Stage progress is approved as workflow progress: Filed 0%, Hearing 20%, Evidence 40%, Arguments 60%, Judgment 80%, Closed 100%. Future earnings use PKR, Asia/Karachi calendar-month boundaries and `paid_at` for received amounts. The aggregate RPC and dashboard remain deferred; fee/status fields do not represent payment processing.

## Indexes, realtime, storage
Indexes cover the current access paths: request citizen/lawyer status and time; cases by lawyer creation/hearing and accepted-request identity; shares by citizen/lawyer; updates by case/lawyer; notifications by recipient/unread state; history by citizen; lawyer directory and category filters; credentials and reports by status/owner; and audit pagination by timestamp/ID. Query-plan and selectivity review still requires representative data. Realtime is not configured by these migrations; if enabled later, scope subscriptions to authorized shared updates, request status and recipient notifications, refetch after reconnect, and unsubscribe on signout. Never broadcast private payloads.

Two private buckets hold files (since 2026-12-28): `voice-notes` (1 MB, `audio/mp4`, `<lawyer>/<case>/<uuid>.m4a`) and `bar-cards` (2 MB, `image/jpeg`, `<applicant>/<uuid>.jpg`). Files are never overwritten. The policies on `storage.objects` allow a voice note only for the lawyer and for the client of the shared case, and a bar card only for the applicant and the admins. The owner of a file can always read and delete it.

## Offline / privacy
Reviewed content downloaded/versioned atomically; bundled approved fallback; never import draft JSON into production. Local history sync uses stable IDs and explicit pending/deleted state; protect per-user cache, prevent deleted rows resurrecting, purge on account change, define retention. Requests, case writes, reporting and payments require online confirmation. GPS sorting local; no coordinates in requests, analytics, errors, logs. Legal AI optional and only article text, not user narrative. No closed-app push in MVP.

## Development and deployment

- **Project:** the development project is `haqsathi-app`, ref `sobgiohswfmnifhkynbu`, on the Free plan. Add `--remote=sobgiohswfmnifhkynbu` to every command. Never use the other project, `qhcritemlfkjzujqcqij`.
- **The app** gets the address and the publishable key from `supabase.local.json`, which Git ignores. It accepts only the development project: the fingerprint of the key is in `lib/core/config/supabase_config.dart`. Both are public client settings; the access rules protect the data.
- **Tests:** GitHub builds the database from `supabase/migrations/` on a machine of its own, runs every `supabase/tests/*_test.sql`, takes the newest migrations out with `supabase/undo/`, and applies them again ([workflow](../.github/workflows/database-tests.yml)). It uses no secrets and no hosted project.
- **A change:** one new file in `supabase/migrations/`, its tests, and an undo script with the same name in `supabase/undo/`. Apply it only when the tests are green: `db push --dry-run`, then `db push --yes`, with a comparison of the schema before and after.
- **Never** edit a migration that was applied, and never run `migration repair`, a reset or an undo script on the hosted project without the owner. The Free plan has no automatic backups.
