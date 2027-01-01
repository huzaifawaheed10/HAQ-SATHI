# Supabase backend specification

## Current project (2027-01-01) — read this first

The app now targets the Free-plan project `haqsathi`, ref `rsfpmwlugsoyxbapcdil` (Mumbai, `ap-south-1`), created at the owner's request. It replaces `sobgiohswfmnifhkynbu`, which was not changed. Sections below that name the old ref are history: their connection settings, commands and fixture scripts do not apply to the new project.

It holds the four original migrations unchanged, plus:

| Migration | Adds |
|---|---|
| `20270101141000_participant_access_earnings` | `get_my_consultation_requests` (counterpart names, paged), `get_my_shared_cases`, `get_my_active_sharing`, `get_my_case_list` (use instead of `get_my_cases`), `get_my_earnings('all'/'month')` |
| `20270101141100_admin_governance_content` | `admin_get_overview`, `admin_get_lawyer_application_detail`, `admin_get_reports`, `admin_revise_article_summary`, `admin_publish_article_version`, `admin_withdraw_article`, `admin_save_helpline`; article columns `title_ur`, `source_file`, `amendment_label`; one published version per article |
| `20270101141200_seed_practice_areas` | The six FR-30 categories; Urdu labels need review |
| `20270101141300_allow_short_helplines` | Two-digit helplines such as 15 |
| `20270101170000_account_deletion_guides` | `delete_my_account`, `admin_get_prior_closures`, reviewed arrest guide (`guide_versions`, `admin_save_guide`, `admin_publish_guide`). The project now has 24 tables |

- **Article text:** admins can revise summaries only. Official text enters through a reviewed import, and publishing requires a reviewer, review date, source file, page and amendment label. No article or helpline is loaded.
- **Earnings:** received money uses `paid_at`; all other figures use the case creation date; months are Asia/Karachi.
- **Migration versions differ:** the MCP recorded its own timestamps (`20270101160425` to `20270101161224`), not the file names. Contents match by MD5. Do not run `supabase db push` against this project until the history is aligned, because the CLI would treat every file as new.
- **Administrators:** none exist. Provision the first one through the SQL editor after that person signs in.
- **Account deletion** (`delete_my_account('DELETE')`) is immediate and irreversible, and works without current consent and while suspended. It erases the login, name, phones, questions, notifications and requests. A citizen's lawyer keeps their own case record without the link. A lawyer's cases and shared copies are erased. Kept: audit entries without the actor, open reports, and the license number, bar council, suspension flag and report count of a lawyer who was suspended or had undismissed reports. Admins are refused.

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
| public.lawyer_public_profiles | user_id PK FK auth.users, display_name, bio, city, experience_years, consultation_fee_paisa bigint, available, accepts_pro_bono, education, office_address/hours, case_highlights, office coordinates, office_pin_shared_at, is_listed | public only while listed, active, verified and currently consented; owner edits allowed columns; listing is admin-controlled; pin coordinates require explicit share RPC and timestamp |
| app_private.lawyer_credentials | lawyer_user_id PK FK auth.users, submitted_license, bar_council, verified_license nullable, status pending/verified/rejected/suspended, rejection_reason, suspension_reason, reviewed_by, reviewed_at | not API-exposed; applicant/admin RPC access; verification must match submitted license; normalized active submitted-license uniqueness; no evidence path/storage |
| public.practice_areas | bigint identity PK, name_en text, name_ur text | read active catalog; catalog writes are not granted to clients |
| public.lawyer_practice_areas | lawyer_user_id FK lawyer_public_profiles, practice_area_id FK practice_areas, composite PK | owner edits; public verified projection only |
| public.lawyer_languages | lawyer_user_id FK lawyer_public_profiles, language_code text, composite PK | owner edits; approved language codes |
| public.lawyer_courts | lawyer_user_id FK lawyer_public_profiles, court_name text, composite PK | owner edits |
| public.consultation_requests | UUID id, citizen_id/lawyer_id FK auth.users, purpose, description, citizen_shares_phone, lawyer_shares_phone, status sent/accepted/declined, decided_at, idempotency_key; unique `(citizen_id, idempotency_key)` | participants read; submission and one-time decisions through RPCs; a phone is returned only after acceptance and its owner’s explicit per-request choice |
| public.request_articles | request_id FK consultation_requests + article_no composite PK | participants read; inserted atomically by request RPC |
| app_private.cases | UUID id, lawyer_id, accepted_request_id, selected_citizen_id, title, court, case_type, stage, generated progress_percent, hearing_at, closed_at | lawyer-only; optional link must match the same lawyer and citizen on an accepted request; link alone does not share; `create_case` requires a separate explicit sharing choice and current client consent |
| app_private.case_private | case_id PK FK cases, client_name, notes, reminder_minutes, fee_amount_paisa bigint, payment_status, paid_at | lawyer only through scoped RPC; free requires zero fee, paid requires positive fee and timestamp; no payment processing |
| public.case_shares | case_id PK, lawyer_user_id, citizen_id, title, court, stage, generated progress_percent, hearing_at, shared_at | composite FK ties both participants to the private case; selected client gets read-only history with current consent, including after lawyer suspension; no notes, fees, private client name or reminders |
| public.case_updates | UUID id, case_id, lawyer_user_id, body, visible_to_client, posted_at | composite FK binds updates to assigned lawyer; active verified lawyer reads/writes through guarded RPCs; selected client sees explicitly visible rows only |
| public.notifications | id PK, recipient_id, kind, related_id, created_at, read_at | recipient reads and marks read; trusted RPC inserts; payload contains no private narrative |
| public.question_history | id PK, citizen_id, question, matched_article_nos, created_at | owner-only; owner can delete; retention/local sync policy remains a gate |
| public.article_versions | `(article_no, version)` composite PK, title, official_text, summaries, keywords, source, reviewer, status and timestamps | anonymous/authenticated read only when published and reviewed; admin write controls deferred; no content rows seeded by these migrations |
| public.helplines | id PK, names, phone, jurisdiction, source_url, verified_at, active | public read only active verified rows; content editing deferred until the governance phase |
| public.reports | UUID id, reporter_id/lawyer_id, reason, details, status open/dismissed/action_taken, resolution metadata | reporter reads own submissions; admin reads and resolves through RPC; suspension and report resolution are atomic and audited; accused cannot see reporter details |
| app_private.audit_events | id PK, actor_id FK auth.users, action, target_type, target_id, occurred_at, reason | not API-exposed; append-only trusted writes; admin read through RPC; no secrets or case contents |

Public directory projection returns only approved verified and active lawyer fields (display name, city, practice areas, courts, languages, experience, fee, availability, office details/consented pin, reviewed public highlights). No personal phone or credentials evidence. Use secure projection with explicit grants and tests; avoid owner-bypass views. Counts/ratings never invented; omit rating filters until feature approved. Case count claims require defined source.

## Authorization and operations
Enable RLS on every exposed table and restrict grants to least privilege. Anonymous access only reviewed public content if approved. Default deny; policies for select/insert/update/delete with both USING and WITH CHECK as applicable; ownership checks use auth.uid() and trusted role state, not editable user metadata. Column grants or narrowly scoped RPCs prevent changing role, status, owner, recipient, reviewer, price ownership and audit fields. Revoke default PUBLIC execute on privileged functions; use invoker by default; if definer required, fixed search_path, explicit qualified objects and authorization, narrow grants, no dynamic SQL. Test with ordinary authenticated roles, not service role.

### Development RLS and grant matrix

The four ordered migrations under `supabase/migrations/` implement this matrix in the isolated development project. Every application table has RLS enabled; `app_private` is not an API-exposed schema and its tables receive no direct client grants. Public/private data is separated by table and RPC return shape, not by UI filtering. The former monolithic workflow migration is superseded by focused auth/directory, request/case, and moderation/audit files.

| Principal | Allowed data and operations | Explicitly denied |
|---|---|---|
| `anon` | Read listed lawyer public profiles and their public practice areas/languages/courts; read published-and-reviewed articles; read active verified helplines | Profiles, contacts, credentials, requests, cases, histories, reports, notifications, audit data, all writes and private RPCs |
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
- **Case sharing withdrawal:** an owning lawyer whose account remains active may revoke future case projection updates during suspension or outdated consent; deactivated accounts cannot act. The RPC locks credentials then account role, permits only verified or suspended lawyer credentials, changes only share state and notification, and returns only the withdrawal timestamp. It grants no private case access. The last projection and already-visible updates remain read-only to the selected client; future case edits do not update that snapshot. Before confirming, the UI must warn that prior history remains and may have been copied.
- **Case cardinality:** preserve 0..N cases linked to one accepted request; there is no uniqueness constraint on `accepted_request_id`.
- **Earnings:** amounts remain integer paisa (PKR); future monthly aggregation uses Asia/Karachi calendar boundaries and payment dates (`paid_at`). No earnings RPC or dashboard aggregation is part of this phase.
- **Public count and reports:** public case counts remain hidden for the MVP. Report resolution remains manual; no automatic threshold, suspension or appeal policy is added.
- **Phone OTP:** defer production phone OTP until provider availability, country coverage, rate limits and cost are confirmed. Keep SMS disabled.
- **Retention (superseded 2027-01-01):** account deletion is implemented; see the top of this file.
- **Unchanged approved boundaries:** no citizen GPS storage, no case-note/fee/reminder exposure, no automatic share from request linking, no unreviewed legal content, ratings, voice storage, AI or paid service.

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
- Have the implemented account deletion and retention rules reviewed before public release.
- Confirm social-auth provider configuration and costs. Phone OTP remains deferred. No SMS provider is enabled.
- Approve official legal sources, qualified reviewers and helpline numbers before content release.
- Ratings, voice-note storage, optional AI, file uploads and unreviewed legal/helpline content remain deferred.

### PRD alignment and phase boundaries

- The database foundation supports account/consent records, lawyer review, discovery filters, requests, accepted-contact checks, private/shared cases, stage tracking, fee status, reports and moderation audit.
- FR-22 reminder delivery is a device-local Flutter responsibility; the database only stores the hearing time and private reminder offset. FR-24 has notification rows but no push delivery or realtime publication configuration.
- FR-25 earnings aggregates are served by `get_my_earnings`.
- FR-32's public case count is not available under the current privacy boundary. FR-37 and FR-39 are served by the admin RPCs listed at the top; admins have no direct citizen case or contact access.
- Ratings, voice-note storage, AI, file uploads and unreviewed legal/helpline content remain deferred by the owner's decisions. Migrations seed no legal text, helpline, lawyer profile, or public metric.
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
| review/suspend/reinstate lawyer | active consented admin; license must match normalized submission; approve/reject/suspend/reinstate is audited; suspension cancels pending requests with in-app notifications and blocks discovery/case mutation; reinstatement requires admin review and an explicit relisting choice; existing client projection remains read-only |
| send request | active consented citizen, currently consented verified/listed/available lawyer, valid purpose/description; idempotent; article IDs optional; phone remains undisclosed |
| decide request | assigned active lawyer, sent -> accepted/declined exactly once; suspension cancels still-sent requests and notifies; account-state/request locks serialize races |
| accepted contact | participant only, accepted request and both owners’ current explicit choices; return only counterpart contact; owner-only withdrawal blocks future lookups; no emergency contact or bulk listing |
| save case / share | active consented verified lawyer; optional accepted request belonging to same lawyer; link does not share; explicit choice plus current client consent creates the projection; private and shared writes are atomic; multiple cases may link to one request |
| withdraw case sharing | owning active account with verified or suspended lawyer credentials; consent freshness is not required; deactivated accounts are denied; set `withdrawn_at`, notify client, freeze projection and preserve history; return no private case fields |
| post update / advance stage | owning lawyer, serialized against suspension, validate stage transition and explicit visibility; after share withdrawal private case changes do not update the client snapshot; closed sets `closed_at` |
| mark paid | owning lawyer, valid status and amount, consistent paid_at; no payment processing |
| submit report / resolve | active consented citizen reports a listed lawyer; admin dismisses or resolves with suspension and audit; no automatic report-count threshold |
| publish content | authorized admin records actual reviewer/date/source, versioned publish; no unreviewed production content |
| analytics | lawyer aggregate only own fees/cases; admin counts only, no private narratives or fees; counts from authoritative records |

Stage progress is approved as workflow progress: Filed 0%, Hearing 20%, Evidence 40%, Arguments 60%, Judgment 80%, Closed 100%. Future earnings use PKR, Asia/Karachi calendar-month boundaries and `paid_at` for received amounts. The aggregate RPC and dashboard remain deferred; fee/status fields do not represent payment processing.

## Indexes, realtime, storage
Indexes cover the current access paths: request citizen/lawyer status and time; cases by lawyer creation/hearing and accepted-request identity; shares by citizen/lawyer; updates by case/lawyer; notifications by recipient/unread state; history by citizen; lawyer directory and category filters; credentials and reports by status/owner; and audit pagination by timestamp/ID. Query-plan and selectivity review still requires representative data. Realtime is not configured by these migrations; if enabled later, scope subscriptions to authorized shared updates, request status and recipient notifications, refetch after reconnect, and unsubscribe on signout. Never broadcast private payloads. Voice notes and license evidence require explicit storage approval; no sensitive bucket is created.

## Offline / privacy
Reviewed content downloaded/versioned atomically; bundled approved fallback; never import draft JSON into production. Local history sync uses stable IDs and explicit pending/deleted state; protect per-user cache, prevent deleted rows resurrecting, purge on account change, define retention. Requests, case writes, reporting and payments require online confirmation. GPS sorting local; no coordinates in requests, analytics, errors, logs. Legal AI optional and only article text, not user narrative. No closed-app push in MVP.

## Development and deployment

### Owner-confirmed development target and deployment checkpoint

- **Target:** `haqsathi-app`, ref `sobgiohswfmnifhkynbu`, Supabase Free. The protected original is `qhcritemlfkjzujqcqij` and is not a deployment target.
- A prior CLI target banner used the environment label `production`; the owner has now explicitly confirmed the separate ref above is the development project. Keep every remote command pinned to `--remote=sobgiohswfmnifhkynbu` regardless of the linked-target label.
- **Pre-deployment isolation:** the owner confirmed the development database was empty, disposable, had no application tables or real users, and was exclusively for development. The pre-deployment remote migration count was reported as zero.
- **Dry run:** the owner ran `npx supabase db push --remote=sobgiohswfmnifhkynbu --dry-run`. It listed, in order, `20261214132350_core_schema_security.sql`, `20261214154137_auth_directory_security.sql`, `20261214154139_request_case_workflows.sql`, and `20261214154141_admin_moderation_audit.sql` without applying them.
- **Deployment:** the owner reports all four migrations were subsequently applied successfully and the CLI returned `Finished supabase db push` without reported errors. Codex did not execute the push. No redeployment is authorized or needed.
- **Post-deployment results:** four local and remote migration versions match; lint passed for `public` and `app_private` with owner-confirmed exit code 0; 22 tables (16 public and six private) have RLS enabled, with 30 policies and 25 foreign keys; 44 live routines include 43 application-defined routines. pgTAP 1.3.3 is installed. The third pgTAP run passed all 212 assertions; concurrency scenarios remain unexecuted.
- **Diagnostic review:** owner-provided catalog outputs both end in `ROLLBACK`; all four migration versions, 22 RLS-enabled tables, 30 policy names, 25 foreign keys, and 43 application function names were present. All 38 application `SECURITY DEFINER` functions show empty search paths; no app-defined public RPC is executable by anon, and private tables/columns have no direct client privileges. Lint output says `No schema errors found`; PowerShell wrapped stderr as `NativeCommandError` and the native exit code was not captured. Full semantic equivalence of policies, foreign keys and routine bodies is not established by name/count comparisons.
- **Final pretest review:** the owner reports the separate native lint exit code was 0. The final inventory completed through `ROLLBACK` (its process exit code was not captured), records zero Auth and application rows, and shows pgTAP version 1.3.3 available but not installed. All 43 captured application function bodies match migration source after whitespace normalization; all 25 FK mappings and delete actions match; policy names, roles, operations and principal predicate terms match, subject to PostgreSQL expression rendering differences. These comparisons do not replace runtime RLS tests. The pre-test consent function fingerprint is `a721bc9eb13339e3c7e3db8c2fc81a7e`.
- **Extra routine and defaults:** `public.rls_auto_enable()` is a `postgres`-owned `SECURITY DEFINER` event-trigger function with `search_path=pg_catalog`, used by enabled `ensure_rls` for new public tables. The function resembles the Supabase documented example, but its origin was not proven. Its null ACL confers PUBLIC execute; event-trigger functions cannot be invoked as ordinary functions. The service role also retains TRUNCATE/REFERENCES/TRIGGER on public tables via defaults; review these observations and exposed API schemas before claiming complete privilege parity. Do not change grants without approval.
- **Execution boundary:** the owner’s VS Code terminal has CLI authentication. The Codex command runner does not. The owner runs authenticated Supabase commands and any database-password-based `psql`/`pg_prove` sessions locally; never paste access tokens, database passwords or private keys into chat. Codex can review sanitized command output, SQL files and local static checks.
- **Current local state:** the four migration files remain unchanged from the pre-deployment hash checkpoint (their SHA-256 values are recorded in `docs/TASKS.md`). Native client tooling is installed under the ignored `supabase/.temp/native-tools/`; PostgreSQL 18.7 `psql`, Strawberry Perl and `pg_prove` 3.37 were verified. The owner-provided inventory, schema and privilege outputs were reviewed; documented observations include the extra platform-style `public.rls_auto_enable` event trigger with unverified origin and broader `service_role` defaults. No platform routine or grant was changed.

### Owner and Codex execution boundary

| Work | Owner's authenticated VS Code terminal | Codex workspace |
|---|---|---|
| Supabase project listing, remote migration history, dry run, deployment and remote lint | Run with the project-specific `--remote=sobgiohswfmnifhkynbu` flag; retain the exact target banner and output locally | Do not retry without the owner's CLI login; review only sanitized output and migration files |
| Database connection, pgTAP and concurrency cases | Configure the development DB connection locally and run `psql`/`pg_prove`; keep database password, pgpass file and CA private | Do not request or receive credentials; review assertion summary, SQLSTATEs, counts and final synthetic states |
| Local documentation/source checks | Share only non-secret results | Update docs, inspect SQL/tests, run whitespace/static inventory checks; do not deploy or modify hosted data |

### Flutter development configuration (Stage B)

The Git-ignored `supabase.local.json` now uses the isolated development
project URL and its matching default publishable key. The original project's
key is not used. `supabase.local.example.json` contains placeholders only.
Startup validates the exact development URL and a SHA-256 fingerprint of
the approved development publishable key before initializing Supabase, then
provides the client through an overrideable Riverpod provider. Mismatch,
missing values and initialization failures show localized safe messages.
The key and its fingerprint are public client configuration, not authorization;
RLS and server permissions remain mandatory. A rotated or replacement
development publishable key requires updating both the ignored file and the
reviewed source fingerprint; do not silently accept a different project/key.

The existing `crypto` 3.0.8 package was promoted from transitive to direct
dependency with offline resolution for the fingerprint check. The local pin
matched the retrieved development key and a read-only GET of the development
Auth settings endpoint returned HTTP 200. No users, database rows or providers
were changed. With local configuration ready, use
`flutter run --dart-define-from-file=supabase.local.json` only when a later
approved task calls for launching.

### Native Windows runtime-test tools

The following are preparation instructions only. Do not install them until the owner approves the tool installation.

**Required:**

1. Download the x64 installer from the [official PostgreSQL Windows installer page](https://www.postgresql.org/download/windows/) (EDB installer). In **Select Components**, select **Command Line Tools** only; a local PostgreSQL server, pgAdmin and Stack Builder are not required. Match the client major version to the development database version shown by the dashboard. Add that install's `bin` directory to the user `PATH` as described in the [EDB Windows instructions](https://www.enterprisedb.com/docs/supported-open-source/postgresql/installing/windows/). This supplies `psql` and libpq.
2. Install the current 64-bit MSI of [Strawberry Perl](https://strawberryperl.com/) for Windows. Its distribution includes `cpanm`; in a new PowerShell terminal run `cpanm TAP::Parser::SourceHandler::pgTAP` to install the pgTAP test adapter/`pg_prove` from CPAN ([module instructions](https://metacpan.org/dist/TAP-Parser-SourceHandler-pgTAP)).
3. Open a new terminal and verify `psql --version`, `perl --version`, `cpanm --version`, and `pg_prove --version`. If the module installer reports missing build prerequisites, stop and review before adding further packages; do not install unrelated tools.

**Optional:**

- `pg_dump` and `pg_restore` are included with PostgreSQL Command Line Tools. They are not needed for the rollback-wrapped pgTAP run; keep them available only for an explicitly approved logical-export/restore exercise if the database later contains valuable data. A SQL dump is not a complete backup of Supabase-managed Auth, Storage or platform configuration.
- pgAdmin is a GUI alternative for read-only inspection, but is not needed for the test plan. A local PostgreSQL server is not needed. Docker is prohibited and not part of this setup.

### Secure connection configuration

1. In the **development** project dashboard, open **Connect**, choose the session-pooler parameters, and download the database CA certificate from Database Settings. Use the exact host, port and username shown there; do not copy connection details from the protected original project. Supabase recommends `sslmode=verify-full` with its CA certificate for command-line connections ([PSQL guide](https://supabase.com/docs/guides/database/psql)).
2. Store the database password only in `%APPDATA%\postgresql\pgpass.conf`, outside the repository, using this single-target format (replace every placeholder locally):

   ```text
   <dashboard-host>:<dashboard-port>:postgres:<dashboard-username>:<database-password>
   ```

   Restrict the file to the current Windows account. Do not use `PGPASSWORD`, put the password in a command, or send it to Codex. Escape `:` and `\` inside a password with `\` in the pgpass file. On Windows libpq reads `%APPDATA%\postgresql\pgpass.conf` by default; `PGPASSFILE` can point to another protected path ([PostgreSQL password-file docs](https://www.postgresql.org/docs/current/libpq-pgpass.html)).
3. Set per-terminal environment values from the dashboard (these are placeholders, not secrets to commit):

   ```powershell
   $env:PGHOST = '<development session-pooler host>'
   $env:PGPORT = '<development session-pooler port>'
   $env:PGDATABASE = 'postgres'
   $env:PGUSER = '<development session-pooler username>'
   $env:PGPASSFILE = Join-Path $env:APPDATA 'postgresql\pgpass.conf'
   $env:PGSSLROOTCERT = '<path to downloaded development CA certificate>'
   $env:PGSSLMODE = 'verify-full'
   ```

4. Confirm the connection target before every script with `psql -X -v ON_ERROR_STOP=1 -c "select current_database(), current_user, current_setting('server_version');"`. The `PGHOST` must come from the development project's Connect panel. If connection fails, stop; do not switch to the protected project's host or relax TLS verification.

### Executing pgTAP and concurrency checks

The four migrations have been applied to the confirmed development ref. The owner approved this pgTAP file's synthetic `.test` identities and transaction-wrapped administrator fixture. It uses `BEGIN`/`ROLLBACK` and has 212 assertion calls. It must not be run against the protected project or a database containing real users/data.

1. The owner reports pgTAP 1.3.3 was installed successfully for the first test run. Do not reinstall it.
2. From the repository root in PowerShell, run:

   ```powershell
   pg_prove --ext .sql --host $env:PGHOST --port $env:PGPORT --dbname $env:PGDATABASE --username $env:PGUSER .\supabase\tests\core_rls_workflows_test.sql
   ```

   The owner has authorized synthetic fixtures and temporary replacement of `app_private.current_consent_version()` inside the rollback-wrapped test. pgTAP 1.3.3 is installed. The third run's saved report shows 212 tests passed in 59 seconds; the owner confirms exit code 0. The independent post-test output shows the original consent fingerprint and zero rows in all 22 application tables and Auth. On any future run, capture the exit code and summary, do not add `--ignore-exit`, and repeat the independent fingerprint and count verification even if the test fails. A passing rollback-wrapped suite does not verify two-session concurrency ([pgTAP `pg_prove` reference](https://pgtap.org/pg_prove.html)).
3. All six owner-approved coordinated concurrency cases passed with observed blocking, expected transaction outcomes and independent read-only verification. The final check confirms all six scenario states, privacy boundaries, notification/audit counts and unchanged consent fingerprint. See `supabase/tests/concurrency_results.md` for evidence and limitations; the owner-approved synthetic fixture cleanup has since committed and its independent verification passed.
4. The two transaction sessions intentionally commit outcomes; a third read-only observer must prove B is blocked by A through `pg_blocking_pids`. Setup and final results have separate scripts. Cleanup is prepared but requires separate explicit approval because it removes synthetic audit rows and follows restrictive foreign keys. Do not reset or perform broad deletion.

### Post-deployment checks and recovery

**The owner reports the four-migration push completed. Do not rerun it.** The report does not replace remote migration-history, lint or schema-inventory verification.

1. The owner-provided migration history, lint output and final inventory were reviewed. Migration versions match; the owner confirmed lint exit code 0. Pre-test Auth/application counts were zero, and the consent fingerprint was captured.
2. From the project root, use the verified Session pooler settings and run `psql -X -v ON_ERROR_STOP=1 -f .\supabase\diagnostics\post_deploy_schema_inventory.sql`. The script runs in a repeatable-read, read-only transaction and returns catalog metadata only. Compare its exact names and privileges against the local migration files. Expected source inventory: 22 application tables (16 in `public`, six in `app_private`), all with RLS; 30 policies; 25 foreign keys; 43 function definitions (24 public, 19 private), including 38 `SECURITY DEFINER` functions. Counts alone do not establish parity.
3. The extra routine `public.rls_auto_enable` was inspected; its behavior resembles Supabase's event-trigger example, but its creation history remains unverified. The supplemental inventory reviewed effective client table and column privileges and default ACLs; check schema exposure separately in the dashboard.
4. The owner approved the rollback-wrapped pgTAP fixture and temporary consent-function replacement. The 212 assertions passed, and the saved post-test inventory showed zero rows in all 22 app tables and Auth plus the original consent-function fingerprint. The coordinated Scenario 01 retry has since passed. This workspace's default network sandbox denied TCP access; with separate automatic approval, the fixed development connection succeeded outside the sandbox using the previously verified local CA and password file.
5. The owner-run concurrency preflight saved at 23:58 on 2026-12-15 confirmed the empty application/Auth baseline and original consent fingerprint before fixture setup; the owner reported connection and preflight exit codes 0. The subsequent fixture setup output ends in `COMMIT` and its independent read-only verifier ends in `ROLLBACK` after its assertion block. It initially confirmed eight synthetic accounts, six active verified listed/available lawyers, six requests (two pending, four accepted), four linked filed/unpaid cases, two active shares, 18 notifications and six application approval audit events. All six request and four case IDs match the setup map. After all six scenarios, that synthetic state contained five accepted/one cancelled request, zero active and two withdrawn shares, 22 notifications and twelve audit events. The separately approved cleanup has since restored zero application and Auth-user rows. Do not rerun setup or completed scenarios.

### Concurrency fixture Stage A and owner commands

The files below are local test assets. Setup and fixture verification were executed by the owner; all six coordinated scenarios subsequently passed:

- `supabase/tests/concurrency_fixture_manifest.md` — eight deterministic Auth UUIDs, six deterministic request idempotency keys, and expected initial state.
- `supabase/tests/concurrency_fixture_preflight.sql` — read-only zero-row and consent-fingerprint guard.
- `supabase/tests/concurrency_fixture_setup.sql` — one guarded transaction for Auth identities, the one synthetic admin bootstrap, consent, six lawyer applications/reviews, six requests and four cases.
- `supabase/tests/concurrency_fixture_verify.sql` — read-only post-setup count and generated ID map.
- `supabase/tests/concurrency_blocking_observer.sql` — read-only `pg_blocking_pids` check.
- `supabase/tests/concurrency_scenario_verify.sql` — read-only individual scenario state verification; blocking and SQLSTATE evidence remain separate.
- `supabase/tests/scenario_01_runbook.md` — historical three-window instructions; the first attempt timed out before blocking was observed.
- `supabase/tests/concurrency_coordinator.js` — proposed single-scenario, automatically coordinated runner; `concurrency_coordinator_offline_test.js` simulates control flow locally without PostgreSQL. A live execution requires the owner's approval for the selected scenario.
- `supabase/tests/concurrency_fixture_result_verify.sql` — final synthetic state and privacy-boundary verification.
- `supabase/tests/concurrency_fixture_cleanup_preview.sql` plus `concurrency_fixture_scope_guard.sql` — read-only cleanup scope checks. The separately gated `concurrency_fixture_cleanup.sql` is prepared but may run only after separate explicit cleanup approval.

The setup SQL inserts synthetic `auth.users` rows directly, matching the method
used by the passing rollback-wrapped pgTAP fixture. Supabase manages the Auth
schema, so this is intentionally test-only; these passwordless rows cannot sign
in and do not validate Auth Admin API creation, token issuance, refresh or real
session behavior ([Supabase User Management](https://supabase.com/docs/guides/auth/managing-user-data)).

Use three PowerShell windows (A, B, observer), each with development connection settings. The previously owner-verified Session pooler target is host `aws-1-eu-west-1.pooler.supabase.com`, port `5432`, database `postgres`, user `postgres.sobgiohswfmnifhkynbu`, `PGSSLMODE=verify-full` and the development CA. Reconfirm every value against the development dashboard; the project-ref username must end in `sobgiohswfmnifhkynbu`. Never use the protected ref or `supabase.local.json`.

Use the development dashboard to independently confirm the exact session-pooler
host, port and tenant username. Set the existing private `PGPASSFILE` and
development `PGSSLROOTCERT` paths locally; never print their contents. Then run
each of these single-line PowerShell commands from the workspace root:

```powershell
$env:PGHOST = 'aws-1-eu-west-1.pooler.supabase.com'; $env:PGPORT = '5432'; $env:PGDATABASE = 'postgres'; $env:PGUSER = 'postgres.sobgiohswfmnifhkynbu'; $env:PGSSLMODE = 'verify-full'; Remove-Item Env:PGHOSTADDR -ErrorAction SilentlyContinue
$psql = (Resolve-Path '.\supabase\.temp\native-tools\pgsql-client\bin\psql.exe').Path
if ($env:PGHOST -ne 'aws-1-eu-west-1.pooler.supabase.com' -or $env:PGPORT -ne '5432' -or $env:PGDATABASE -ne 'postgres' -or $env:PGUSER -ne 'postgres.sobgiohswfmnifhkynbu' -or $env:PGSSLMODE -ne 'verify-full' -or $env:PGHOSTADDR -or -not $env:PGSSLROOTCERT -or -not (Test-Path -LiteralPath $env:PGSSLROOTCERT) -or -not $env:PGPASSFILE -or -not (Test-Path -LiteralPath $env:PGPASSFILE)) { throw 'Development connection settings are incomplete or unexpected.' }
& $psql -X -w -h 'aws-1-eu-west-1.pooler.supabase.com' -p 5432 -U 'postgres.sobgiohswfmnifhkynbu' -d postgres -c '\conninfo'; if ($LASTEXITCODE -ne 0) { throw 'Connection or certificate verification failed.' }
```

The successful client `\conninfo` output identifies the host, tenant username,
database and client-side SSL protocol/cipher. Successful `verify-full` also
means libpq validated the pooler certificate and hostname against the local CA.
Supavisor is shared: neither an operator-supplied `target_project_ref` variable,
`current_user`, nor a pooler IP alone independently proves project identity.
The authenticated tenant username and dashboard Connect details jointly establish
the intended route; compare them immediately before each session. Server-side
`pg_stat_ssl` describes the pooler-to-Postgres connection and cannot establish
the client-to-pooler TLS mode.

After owner review of Stage A, run and retain the count-only preflight output:

```powershell
& $psql -X -w -P pager=off -v ON_ERROR_STOP=1 -f .\supabase\tests\concurrency_fixture_preflight.sql -o .\supabase\diagnostics\concurrency_preflight_output.txt
$preflightExit = $LASTEXITCODE
if ($preflightExit -ne 0) { throw "Read-only baseline preflight failed: $preflightExit" }
```

The owner already ran guarded setup and fixture verification successfully according to their saved SQL output. The commands below are historical documentation only: do not rerun setup against the committed fixtures or rerun Scenarios 01-06, which passed:

```powershell
& $psql -X -w -P pager=off -v ON_ERROR_STOP=1 -v target_project_ref=sobgiohswfmnifhkynbu -v allow_persistent_fixture_setup=sobgiohswfmnifhkynbu -f .\supabase\tests\concurrency_fixture_setup.sql -o .\supabase\diagnostics\concurrency_fixture_setup_output.txt
$setupExit = $LASTEXITCODE
if ($setupExit -ne 0) { throw "Setup failed or commit outcome is unknown: $setupExit; do not rerun, inspect read-only state." }
& $psql -X -w -P pager=off -v ON_ERROR_STOP=1 -f .\supabase\tests\concurrency_fixture_verify.sql -o .\supabase\diagnostics\concurrency_fixture_verify_output.txt
$verifyExit = $LASTEXITCODE
if ($verifyExit -ne 0) { throw "Fixture verification failed: $verifyExit; stop and inspect read-only state." }
```

The generated IDs are provisional until `COMMIT` is confirmed. A pre-commit SQL
error aborts the open transaction and psql disconnect rolls it back. If output or
connection is lost around or after COMMIT, do not rerun setup: from a fresh,
verified development connection run the read-only preflight and fixture verifier.
An empty baseline indicates no committed setup; a full matching fixture
indicates a committed setup. Stop and investigate any mixed/uncertain state; do
not perform cleanup without separate approval. Preserve IDs in ignored local
diagnostics output. Set the checked connection variables independently in three
PowerShell windows, then launch:

```powershell
# Window A
$env:PGAPPNAME = 'haqsathi-concurrency-A'
& $psql -X -w -P pager=off

# Window B
$env:PGAPPNAME = 'haqsathi-concurrency-B'
& $psql -X -w -P pager=off

# Window C: run after copying the numeric backend PIDs from A and B.
$sessionA = 12345 # Replace locally with A's pg_backend_pid().
$sessionB = 23456 # Replace locally with B's pg_backend_pid().
& $psql -X -w -P pager=off -v ON_ERROR_STOP=1 -v "session_a_pid=$sessionA" -v "session_b_pid=$sessionB" -f .\supabase\tests\concurrency_blocking_observer.sql
```

In A/B first enter `\set VERBOSITY verbose`, then begin with `BEGIN; SET LOCAL lock_timeout='20s'; SET LOCAL statement_timeout='45s'; SET LOCAL idle_in_transaction_session_timeout='120s'; SELECT pg_backend_pid();`. Run the SQL for each scenario in `concurrency_scenarios.md`. **A must appear in `pg_blocking_pids(B_PID)`** before A commits. If blocking proof is absent in 10 seconds, cancel B with Ctrl+C, roll back B, then roll back A. Run `concurrency_scenario_verify.sql` for each slot and retain separate blocking, SQLSTATE and transaction evidence. After all six outcomes, run `concurrency_fixture_result_verify.sql`; it checks notifications, audit counts, request/case states, client snapshot retention and suspended-lawyer private-case access without printing private values.

Cleanup is a separate, still-unapproved operation. Its preview must pass and the owner must separately approve deleting the 12 synthetic audit events and all test fixtures. Only then may the guarded cleanup script be run with `-v target_project_ref=sobgiohswfmnifhkynbu -v approve_fixture_cleanup=DELETE_ONLY_THE_EIGHT_HAQSATHI_SYNTHETIC_ACCOUNTS`. It removes rows in FK dependency order, verifies all 22 app tables/Auth return to zero, and confirms the consent function is unchanged. It does not remove pgTAP. If a scenario fails, the scope guard stops cleanup; retain rows and request review rather than broadening a delete.

For a focused read-only schema/RLS check in `psql`, expect 22 tables with RLS enabled (16 in `public`, six in `app_private`). The broader read-only inventory above also lists policies, foreign keys, routines and grants:

```sql
SELECT n.nspname AS schema_name,
       count(*) AS table_count,
       count(*) FILTER (WHERE relation.relrowsecurity) AS rls_enabled
FROM pg_class AS relation
JOIN pg_namespace AS n ON n.oid = relation.relnamespace
WHERE n.nspname IN ('public', 'app_private')
  AND relation.relkind IN ('r', 'p')
GROUP BY n.nspname
ORDER BY n.nspname;
```

For a read-only row-count inventory in `psql`, this query generates count-only SELECT statements for all base tables in the two application schemas; `\gexec` executes those generated statements without returning table contents:

```sql
SELECT format(
  'SELECT %L AS relation, count(*) AS rows FROM %I.%I;',
  table_schema || '.' || table_name, table_schema, table_name
)
FROM information_schema.tables
WHERE table_schema IN ('public', 'app_private')
  AND table_type = 'BASE TABLE'
ORDER BY table_schema, table_name
\gexec
SELECT count(*) AS auth_user_rows FROM auth.users;
```

After the concurrency scenarios, verify no non-test Auth identities were added without returning their email values:

```sql
SELECT count(*) AS non_test_auth_accounts
FROM auth.users
WHERE email IS NULL OR email !~* '@haqsathi[.]test$';
```

The owner confirms this database is empty/disposable, and the Free plan has no automatic database backups. No reset, database deletion, project deletion or `migration repair` is allowed. On any failed or partial push, stop; record the exact migration output; inspect `migration list` and the schema using read-only queries; do not rerun `db push` until the state is understood. Draft a reviewed forward corrective migration for repairable state. If safe recovery would require destructive cleanup or reset, stop and request separate owner authorization. The migrations have no down scripts. Free-tier automated backups/PITR are unavailable; the empty target avoids loss of real app records but does not make partial schema changes safe to ignore ([Supabase backups](https://supabase.com/docs/guides/platform/backups)).

### Synthetic cleanup preparation checkpoint

The reviewed development-only cleanup preview and catalog baseline passed read-only. The exact fixture inventory, expected delete counts, scope guards, foreign-key order, connection checks, commands and unexecuted limitations are documented in `supabase/tests/concurrency_cleanup_readiness.md`. The owner approved the guarded cleanup including twelve synthetic audit rows; it committed with psql exit 0. Independent post-checks passed for all 22 empty application tables, zero Auth users, unchanged consent, pgTAP and application schema/privilege fingerprint, and all four migration hashes. Auth and application migration-history content matched their pre-cleanup fingerprints. Retain `cleanup_schema_baseline_output.txt` and the other local evidence; do not rerun cleanup. See `docs/DATABASE_FOUNDATION_REPORT.md`.
