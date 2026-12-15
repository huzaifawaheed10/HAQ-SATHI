# Database foundation verification report

## Scope and outcome

The database foundation has been validated on the isolated Free-tier development
project `haqsathi-app` (`sobgiohswfmnifhkynbu`). The owner authorized and
executed the four migrations, then separately authorized the synthetic fixture
cleanup. Cleanup committed and independent read-only verification passed.
This report does not authorize the next phase, production deployment, or
changes to the protected original project.

## Migrations and schema

The four applied migrations are:

1. `20261214132350_core_schema_security.sql`
2. `20261214154137_auth_directory_security.sql`
3. `20261214154139_request_case_workflows.sql`
4. `20261214154141_admin_moderation_audit.sql`

The owner-provided migration history matched all four local versions. Their
local SHA-256 hashes still match the recorded deployed baseline. The earlier
live inventory found 22 application tables, all with RLS, 30 policies and 25
foreign keys; 43 application-defined routines plus the additional
`public.rls_auto_enable` routine were inventoried. The additional routine
resembles a Supabase event-trigger example; its creation history is unverified.
Database lint for `public`
and `app_private` reported no schema errors; the owner confirmed exit code 0.
The initial live/source comparison was a detailed review, not a formal proof
of equivalent behavior in every circumstance.

After cleanup, the saved application catalog fingerprint matches the immediate
pre-cleanup baseline, including schema and column definitions, types, enums,
constraints, indexes, RLS policy definitions, routines, triggers, relevant
role memberships, relation/column/schema and default ACLs, and pgTAP metadata.
The fingerprint is a drift detector and does not prove the state of every
platform-managed object or every indirect effective privilege.

## Runtime security and concurrency

The recorded third pgTAP run passed all 212 planned assertions in 59 seconds;
the owner confirmed `pg_prove` exit code 0. Its synthetic identities and temporary
consent function change were rolled back and the pre-test zero-row baseline was
verified. pgTAP 1.3.3 remains installed in the `extensions` schema.

All six separately approved concurrency scenarios passed with observed lock
blocking and independent read-only state checks: both request-decision versus
suspension orderings, both case-edit versus suspension orderings, and both
case-sharing withdrawal versus suspension orderings. Expected competing
authorization denials in scenarios 02 and 04 returned SQLSTATE `42501`.
See `supabase/tests/concurrency_results.md` for event-journal paths and details.
These are controlled single executions, not stress tests. The two sharing
scenarios did not independently test earlier case-update rows or a later edit;
the pgTAP suite covers related sequential behavior.

## Authorized cleanup and verification

The final preflight exited 0 and verified the development tenant over
`verify-full` TLS 1.3, exact synthetic fixture state, local migration hashes and
the recorded catalog baseline. The cleanup `psql` process exited 0; its saved
output reports the expected deletion counts and `COMMIT`. It removed eight
synthetic Auth users and their identified application dependents, including 22
notifications and the 12 explicitly approved synthetic audit events.

Independent post-cleanup checks exited 0. Each of the 22 application tables
and `auth.users` contains zero rows. The consent function definition fingerprint
is still `a721bc9eb13339e3c7e3db8c2fc81a7e`. All 25 other Auth data tables
checked are empty. The 85 `auth.schema_migrations` records and four
`supabase_migrations.schema_migrations` records match their immediate pre-cleanup
row-content fingerprints. This confirms the recorded platform baseline, not a
comparison of every table in every Supabase-managed schema.

Local ignored evidence includes `cleanup_preflight_connection_output.txt`,
`cleanup_preflight_preview_output.txt`, `cleanup_execution_output.txt`,
`cleanup_post_verify_output.txt`, `cleanup_zero_inventory_output.txt`, the
before/after schema and platform fingerprints, the pgTAP transcript and all six
concurrency event journals. The read-only platform verification is in
`supabase/tests/concurrency_cleanup_platform_verify.sql`.

## Readiness and remaining gates

The tested database foundation is ready to support a separately authorized
Flutter backend-integration phase against this isolated development project.
Integration, real sign-in and real-device end-to-end behavior have not been
validated. After this foundation checkpoint, Flutter Integration Stage B
retargeted the ignored local configuration to the isolated development URL and
its matching publishable key. A development-only read-only settings request
returned HTTP 200; this is not an Auth or mobile end-to-end test. See
`FLUTTER_INTEGRATION_PLAN.md` for the current bootstrap state and key-pin
rotation requirement.

Production release still requires approved retention/deletion rules, reviewed
Urdu consent localization, verified authentication provider availability and
costs, and legal-content review. Ratings, voice-note storage, optional AI and
other separately deferred features remain outside this validation. No database
reset, migration rewrite, production deployment, Flutter integration, Git
commit or push was performed as part of cleanup.
