# Synthetic fixture cleanup readiness

**Historical preparation:** the owner subsequently approved cleanup, which committed
and passed independent verification. Do not rerun the commands below. See
`../../docs/DATABASE_FOUNDATION_REPORT.md`.

**Preparation only: cleanup and audit-event deletion require explicit owner
approval.** Target only `haqsathi-app` (`sobgiohswfmnifhkynbu`). Preserve this
report, the local Git-ignored `supabase/diagnostics/*_output.txt` evidence and
`concurrency_results.md`. Do not reset the database or remove pgTAP.

## Read-only inventory

The development pooler connection showed tenant user
`postgres.sobgiohswfmnifhkynbu`, TLS 1.3 and `verify-full`; its output is
`cleanup_connection_output.txt`. An operator-supplied ref alone is not proof
of the connected database. The successful inventory and final preview ended in
`ROLLBACK`. `cleanup_inventory_output.txt` records all eight exact synthetic
user IDs, the six generated request IDs, four generated case IDs, the 22
notification IDs, 12 audit IDs, relationships, all 22 application table counts,
the relevant foreign keys, and pgTAP 1.3.3. The eight Auth user IDs and reserved
test emails are also listed in `concurrency_fixture_manifest.md`.

| Table | Expected rows removed |
|---|---:|
| `public.notifications` | 22 |
| `app_private.audit_events` | 12 |
| `public.profiles`, `public.consent_acceptances` | 8 each |
| `app_private.account_roles`, `app_private.user_contacts` | 8 each |
| `public.lawyer_public_profiles`, `app_private.lawyer_credentials` | 6 each |
| `public.consultation_requests` | 6 |
| `app_private.cases`, `app_private.case_private` | 4 each |
| `public.case_shares` | 2 |
| `auth.users` | 8 |

The other ten application tables have zero rows; their expected deletion count
is zero. All 27 Auth tables were countable. Apart from the eight `auth.users`,
only `auth.schema_migrations` was populated (85 platform migration records).
That platform metadata is excluded from deletion. Directly referencing Auth
tables were empty, so no Auth child rows are expected to cascade or be changed.
There are no synthetic reports, case updates, request articles, or lookup rows.

## Safeguards and order

The cleanup takes bounded locks on all application tables, `auth.users`, and
direct Auth user dependents; it then checks the broad fixture guard, exact
notification/audit/request/case IDs and relationships, all 22 application
table row counts and content digests, key synthetic Auth properties, empty
other Auth tables, pgTAP and the consent-function fingerprint. Locks and
guards are within the same explicit transaction as the deletions. Any failed
SQL assertion or lock acquisition stops `psql` (`ON_ERROR_STOP`) and disconnect
rolls back an open transaction. Explicit ref and acknowledgement variables gate
the file, but the ref variable is an operator assertion, not independent
connection proof. Freeze application and Auth activity while cleaning up.

The deletion order is notifications; case updates, shares and private case
rows; cases; request-article links and requests; the 12 narrowly scoped audit
events; lawyer credentials and lookup links; lawyer public profiles; consent,
contacts, roles and profiles; finally the eight Auth users. A final assertion
inside the transaction requires zero app/Auth rows and the original consent
definition before `COMMIT`. The preview and table privileges were checked, but
the destructive SQL path and its actual locks have never been executed. A lost
connection during `COMMIT` leaves its outcome uncertain: stop and inspect the
database read-only; never automatically retry.

`cleanup_schema_baseline_output.txt` is a pre-cleanup read-only fingerprint of
app schemas, columns, types, enums, constraints, indexes, policies, triggers,
routines, relation/column/schema ACLs, default ACLs, relevant role memberships,
event triggers and pgTAP. It is a drift detector, not a formal proof of every
platform object, indirect effective privilege or PostgreSQL security property.
The saved baseline must not be overwritten before the post-cleanup comparison.
The four local migration SHA-256 values are checked separately by the scripts.

## Commands for later use, only after explicit cleanup approval

In the repository root, configure the existing secure connection without
printing credentials (adjust the CA path only if the owner's verified path has
changed):

```powershell
$env:PGHOST='aws-1-eu-west-1.pooler.supabase.com'; $env:PGPORT='5432'; $env:PGDATABASE='postgres'; $env:PGUSER='postgres.sobgiohswfmnifhkynbu'; $env:PGSSLMODE='verify-full'; $env:PGSSLROOTCERT=Join-Path $env:USERPROFILE 'Downloads\prod-ca-2021.crt'; $env:PGPASSFILE=Join-Path $env:APPDATA 'postgresql\pgpass.conf'; $env:PGCONNECT_TIMEOUT='8'; Remove-Item Env:PGHOSTADDR -ErrorAction SilentlyContinue
```

Run the complete read-only preflight immediately before cleanup. The process
override does not alter the machine's PowerShell execution policy. Inspect
`cleanup_preflight_connection_output.txt` for the expected tenant and TLS and
stop unless the preflight exits zero. The preflight also compares the current
catalog with the saved baseline and checks the four migration hashes.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\supabase\tests\concurrency_cleanup_preflight.ps1; "Preflight exit code: $LASTEXITCODE"
```

Only after approval and a fresh successful preflight, run the one atomic cleanup
transaction. The acknowledgement explicitly includes synthetic audit deletion.
Inspect the saved output for the expected `DELETE` counts and `COMMIT`; if the
command errors, the output is incomplete, or the commit outcome is uncertain,
stop and inspect read-only rather than retrying.

```powershell
& .\supabase\.temp\native-tools\pgsql-client\bin\psql.exe -X -w -P pager=off -v ON_ERROR_STOP=1 -v target_project_ref=sobgiohswfmnifhkynbu -v approve_fixture_cleanup=DELETE_ONLY_THE_EIGHT_HAQSATHI_SYNTHETIC_ACCOUNTS -f .\supabase\tests\concurrency_fixture_cleanup.sql -o .\supabase\diagnostics\cleanup_execution_output.txt; "Cleanup exit code: $LASTEXITCODE"
```

After a confirmed commit, run the independent verifier. It checks zero Auth
users and all 22 app tables, the original consent definition and pgTAP, four
local migration hashes, and equality to the reviewed schema fingerprint.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\supabase\tests\concurrency_cleanup_post_verify.ps1; "Post-cleanup verification exit code: $LASTEXITCODE"
```

Before cleanup, negative testing confirmed the post-cleanup SQL rejected the
then-populated database with `psql` exit 3. The later approved cleanup and
positive post-cleanup catalog comparison passed, as documented above.
