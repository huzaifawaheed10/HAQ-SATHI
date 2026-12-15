# Workflow consistency scenarios using two transaction sessions

These are integration checks, not pgTAP assertions. The six runs use two
independent transaction sessions and a third read-only observer to prove
blocking. They target only the isolated Supabase development project and its
committed synthetic fixtures. The normal pgTAP suite uses one transaction and
cannot prove blocking or serialization behavior. After the initial manual
Scenario 01 attempt timed out and rolled back, the owner-approved coordinated
retry passed: B was observed waiting on A, A committed before B, and state/privacy
checks passed. Coordinated Scenario 02 then passed with B's expected `42501`
after A committed. Scenario 03 passed with the case edit committed before
suspension, and Scenario 04 passed with the competing edit rejected with `42501`.
Scenario 05 passed with sharing withdrawal committed before suspension. Scenario
06 passed with suspension committed before withdrawal; see `concurrency_results.md`.

Replace the placeholders with synthetic IDs from the isolated fixture. Do not put
database passwords, API secrets or access tokens in this file.

## Review and approval gate

The 212-assertion pgTAP run passed and rolled back. The owner authorized and
created synthetic fixtures in `haqsathi-app` (`sobgiohswfmnifhkynbu`). The
owner approved all six coordinated scenarios, which passed. Further writes and
cleanup remain separately gated.

## Coordinated runner for review

`concurrency_coordinator.js` uses the installed Node runtime and native `psql`;
it runs **one** selected scenario per invocation. It checks the development
host, tenant user, database, port, `verify-full`, local CA/password-file paths
and exact fixture preconditions, then orchestrates two sessions and a read-only
observer without interactive terminal switching. It obtains backend PIDs inside
the transactions, polls `pg_blocking_pids` automatically, and sends COMMIT to A
only after proving B waits on A. It checks B's expected outcome and runs the
scenario's read-only state verifier. Structured evidence is saved under the
ignored `supabase/diagnostics/*_output.txt` path. It never automatically starts
another scenario or runs cleanup.

Timeouts are bounded: B's lock timeout is 45 seconds, statements 60 seconds,
idle transactions 120 seconds, and observation polling 20 seconds. On missing
blocking evidence, unexpected errors, process interruption or uncertain commit,
the runner stops and disconnects the clients; open transactions roll back when
their connections close. A commit already sent might have succeeded even when
its acknowledgment is lost: check the evidence and database read-only, and do
not retry or clean up until the state is reviewed. No finite timeout or client
disconnect can guarantee recovery from a network partition; inspect before any
subsequent write.

The invocation below is the historical Scenario 01 command; Scenario 01 has
already passed and its synthetic lawyer is now suspended. Do not rerun it:

```powershell
node .\supabase\tests\concurrency_coordinator.js --scenario 01 --execute
```

The command validates its connection environment but cannot independently prove
project identity from an operator-supplied reference. First compare the host and
authenticated tenant username with the development dashboard and confirm the
client `\conninfo` output using `verify-full`. Preserve the runner's evidence file
and exit code. A `SCENARIO_PASS` result requires observed blocking, the expected
transaction result and the read-only state verifier; review its evidence before
considering another scenario. All six passed live; their result report records
the evidence and limitations.

| Ordering | Operation holding the lock first | Expected competing outcome |
|---|---|---|
| Request 1 | Lawyer accepts request | Suspension waits; accepted request remains accepted, with no cancellation notice for it. |
| Request 2 | Admin suspends lawyer | Acceptance waits and fails `42501`; pending request is cancelled with one cancellation notice. |
| Case 1 | Lawyer edits open case | Suspension waits; the edit commits before suspension. |
| Case 2 | Admin suspends lawyer | Edit waits and fails `42501`; the pre-suspension case values remain. |
| Sharing 1 | Lawyer withdraws a shared case | Suspension waits; withdrawal commits once, with one notice and frozen client history. |
| Sharing 2 | Admin suspends lawyer | Withdrawal waits and then succeeds for the still-active account; private case data remains unavailable to the suspended lawyer and the client retains frozen history. |

Use two independent `psql` transaction sessions, A and B, and a third read-only
observer. All use the confirmed development Session pooler and `sslmode=verify-full`.
In each ordering, run A's operation and leave its transaction open. Start B's
competing operation, then use `pg_blocking_pids` from the observer to prove B is
waiting on A before committing A. Do not infer blocking from elapsed time alone.
If no block is proven within 10 seconds, or B returns early, cancel B's active
statement first (Ctrl+C in B if blocked), roll back B, then roll back A and stop.
After A commits, an expected authorization
error aborts B's transaction; issue `ROLLBACK` in B. Preserve sanitized evidence
if any result differs.

## Synthetic fixture and execution procedure

### Stage A files and preflight

- `concurrency_fixture_manifest.md` defines the eight fixed Auth UUIDs and six
  fixed request idempotency keys.
- `concurrency_fixture_preflight.sql` is read-only. It requires all 22 app
  tables and `auth.users` to be empty and checks the original consent-function
  fingerprint before any fixture setup.
- `concurrency_fixture_setup.sql` creates all eight synthetic identities,
  bootstraps only the synthetic admin, records current consent, submits and
  reviews six synthetic lawyer applications using the approved RPCs, submits six
  consultation requests and creates four cases through the normal workflow RPCs.
  It checks the expected counts and commits in one transaction. Case/request
  primary keys are generated by the RPCs and printed for the local test record.
- `concurrency_fixture_verify.sql` performs read-only account, consent, workflow
  state and ID-map checks immediately after setup.
- `concurrency_blocking_observer.sql` accepts session A/B backend PIDs and
  reports whether B is blocked by A without selecting SQL text or row contents.
- `concurrency_scenario_verify.sql` checks one completed scenario's request,
  lawyer, audit, notices and case/share state; blocking, SQLSTATE and transaction
  ordering still need independent session evidence.
- `concurrency_fixture_cleanup_preview.sql` and the shared
  `concurrency_fixture_scope_guard.sql` are read-only and fail if unrelated rows
  or relationships exist.
- `concurrency_fixture_cleanup.sql` is a separate, gated transaction that deletes
  only the fixed test roster and rows linked to its request keys/cases. It is
  prepared only; cleanup requires separate owner approval because it removes
  audit events and the schema uses restrictive foreign keys.

### Cleanup dependency order and limits

The schema intentionally uses `ON DELETE RESTRICT` for Auth identities and
workflow history. An Auth account cannot be deleted first, and app clients have
no cleanup grants. The prepared owner-only cleanup follows this dependency order:

1. Delete notifications addressed to the eight fixed synthetic user UUIDs.
2. Delete case updates and client-share projections for cases linked to the four
   accepted synthetic requests.
3. Delete private case rows, then the four cases.
4. Delete request-article children, then the six requests selected by the fixed
   citizen UUID and six idempotency keys.
5. After separately approving synthetic audit removal, delete only the synthetic
   admin's approval/suspension audit rows targeting the six fixed lawyer UUIDs.
6. Delete the six credential rows (their reviewer FK points to the synthetic
   admin), lawyer lookup children, then public lawyer profiles.
7. Delete consent receipts, contacts, account-role rows and profiles for the
   fixed eight UUIDs; delete those eight Auth identities last.
8. In the same transaction, assert all 22 app tables and `auth.users` are empty
   and the consent-function fingerprint is unchanged, then commit.

The fixture creates no reports, legal catalog rows, question history, phone data
or case updates; the scope guard refuses cleanup if any such unrelated rows are
present. Its checks also require all six scenario outcomes, expected notification
counts and twelve synthetic audit events to match. If a concurrency scenario
fails, cleanup preview intentionally refuses: stop, preserve read-only evidence,
and obtain a reviewed recovery/cleanup decision. The owner-approved product
retention policy is still unresolved, so these audit rows must not be removed
without separate, explicit cleanup approval. A successful cleanup does not
remove the already-installed pgTAP extension.

After explicit Stage B approval, confirm target and TLS, then repeat the read-only
preflight. Run the guarded setup only if it confirms a fresh zero-row baseline.
The printed request/case ID map is provisional until `COMMIT` completes. A setup
error before COMMIT aborts the single transaction; close the failed `psql` session
and inspect read-only state. If the connection or output is lost around COMMIT,
the outcome is unknown: stop and do not rerun setup. From a fresh, verified
development connection inspect the baseline and fixture verification: a zero
baseline indicates no committed setup; a fully verified fixture indicates setup
committed. For mixed or uncertain state, investigate and preserve evidence; do
not reset or clean up without separate approval.

### PowerShell terminals, timeouts and blocking proof

Use three independent PowerShell windows connected to the project-specific
Session pooler. Terminal A runs the lock-holder transaction, terminal B runs the
competing operation, and terminal C runs the read-only observer. Keep the existing
verified development CA, `PGPASSFILE`, `PGSSLMODE=verify-full`, host and username.
Before each session, assert `PGHOST` is the development pooler host and
`PGUSER` ends in `.sobgiohswfmnifhkynbu`; do not reuse app configuration or any
credential from the protected project.

In interactive psql sessions A and B first enter `\set VERBOSITY verbose` to
include SQLSTATE in errors. Start each scenario with:

```sql
BEGIN;
SET LOCAL lock_timeout = '20s';
SET LOCAL statement_timeout = '45s';
SET LOCAL idle_in_transaction_session_timeout = '120s';
SELECT pg_backend_pid();
```

Record both returned PIDs. Once B's operation is waiting, from terminal C run
`psql -X -v ON_ERROR_STOP=1 -v session_a_pid=<A_PID> -v session_b_pid=<B_PID> -f .\supabase\tests\concurrency_blocking_observer.sql`.
The result must show `session_b_blocked_by_a = true`. Poll the read-only query at
most once per second for up to 10 seconds. If it never becomes true, cancel B's
blocked statement with Ctrl+C, `ROLLBACK;` B, then `ROLLBACK;` A and stop. If B
already returned, roll back B before A. Do not increase timeouts to force a pass.

When the expected wait is proven, commit A. Then:

- If B returns the expected successful result, verify its affected state and
  commit B.
- If B returns the scenario's expected SQLSTATE `42501`, record the SQLSTATE,
  roll back B's aborted transaction, and keep A's expected commit.
- On any other result, do not continue to the next scenario. Record sanitized
  output and inspect state read-only. Do not reset, repair, delete or rerun setup.

For a blocked statement, use Ctrl+C in B to cancel it, then issue `ROLLBACK;` in
B and A in that order. If cancellation or rollback is impossible, close B's
`psql` client first, then roll back or close A. Disconnect rolls back any still
open transaction. Never commit an unexpected result. Do not terminate server
backend PIDs. The 120-second idle timeout is a final safety boundary. A lock or
statement timeout aborts the transaction: roll it back before reusing the session.

### Per-scenario evidence to capture

For each of the six runs record: scenario label; project reference; A/B/observer
backend PIDs; operation order; observer result proving B blocked by A; elapsed
time only as supporting detail; B's success or SQLSTATE; whether each transaction
committed/rolled back; final request/case/credential state; notification counts
by expected kind and related synthetic ID; and the one matching suspension audit
event. Do not record query text, database credentials, email values, phone data,
or private case notes. Use read-only comparisons that return booleans/counts for
private values rather than the values themselves.

Expected state after each scenario:

| Scenario | Required final state and side effects |
|---|---|
| 01 accept first | Request accepted; lawyer suspended and unlisted; zero `consultation_cancelled` notices for the request; one suspension audit event. |
| 02 suspend first | Request cancelled; lawyer suspended and unlisted; exactly one cancellation notice for the citizen/request; lawyer decision returns `42501`; one suspension audit event. |
| 03 edit first | Case edit persists before suspension; lawyer suspended and unlisted; request remains accepted; one suspension audit event. |
| 04 suspend first | Lawyer edit returns `42501`; pre-suspension private case values remain unchanged; request remains accepted; one suspension audit event. |
| 05 withdraw first | Share withdrawal commits before suspension; one withdrawal timestamp/notice; citizen snapshot remains frozen; lawyer then suspended; one suspension audit event. |
| 06 suspend first | Lawyer withdrawal succeeds after suspension; one withdrawal timestamp/notice; private case is unavailable to the suspended lawyer; citizen snapshot remains frozen; one suspension audit event. |

After each scenario, run in the observer PowerShell, for example,
`& $psql -X -w -P pager=off -v ON_ERROR_STOP=1 -v scenario_slot=01 -f .\supabase\tests\concurrency_scenario_verify.sql`;
capture the native exit code and use slots `01` through `06` in order. Check the
state result and separate blocking, SQLSTATE and transaction evidence before
marking a scenario passed. After all six run
`concurrency_fixture_result_verify.sql`, the cleanup preview and the count-only
inventory. Cleanup requires separate approval.

## Pending decision versus lawyer suspension

Use lawyers 01 and 02 respectively. Both requests are created by the guarded
setup transaction; request 01 uses idempotency key
`22000000-0000-4000-8000-000000000001`, and request 02 uses
`22000000-0000-4000-8000-000000000002`.

### Decision obtains the account locks first

Start the standard transaction and timeout settings in Session A as the
synthetic lawyer 01, then run:

```sql
set local role authenticated;
select set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000011', true);
select public.decide_consultation_request(
  (select id from public.consultation_requests
   where citizen_id = '11000000-0000-4000-8000-000000000001'
     and idempotency_key = '22000000-0000-4000-8000-000000000001'),
  'accepted', false);
```

Resolve the request by the fixed idempotency key as the lawyer. Leave A open. Start the standard transaction in
Session B as the synthetic admin, then run:

```sql
set local role authenticated;
select set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000002', true);
select public.admin_suspend_lawyer('11000000-0000-4000-8000-000000000011', 'Synthetic concurrency check');
```

Once B is confirmed blocked, run `COMMIT;` in A. When B returns successfully,
run `COMMIT;` in B.

Expected: suspension waits for Session A, then succeeds. The request remains
`accepted` because it was no longer pending when suspension acquired the request
lock. No cancellation notification is created for that request.

### Suspension obtains the account locks first

Start the standard transaction in Session A as the synthetic admin and leave it
open after the suspension RPC returns. Then start the standard transaction in
Session B as synthetic lawyer 02 and run:

```sql
-- Session A
set local role authenticated;
select set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000002', true);
select public.admin_suspend_lawyer('11000000-0000-4000-8000-000000000012', 'Synthetic concurrency check');

-- Session B, started after Session A's suspension returns
set local role authenticated;
select set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000012', true);
select public.decide_consultation_request(
  (select id from public.consultation_requests
   where citizen_id = '11000000-0000-4000-8000-000000000001'
     and idempotency_key = '22000000-0000-4000-8000-000000000002'),
  'accepted', false);
```

Once B is confirmed blocked, `COMMIT;` A; after B receives the expected error,
`ROLLBACK;` B.

Expected: Session B waits, then fails with authorization SQLSTATE `42501` after
the suspension commits. The request is `cancelled` and exactly one
`consultation_cancelled` notification belongs to its citizen.

## Case edit versus lawyer suspension

Use lawyer 03 for the edit-first case and lawyer 04 for the suspension-first
case. Both are open, private cases created by the setup script and their
generated UUIDs are printed by the fixture verifier.

### Case edit obtains the account locks first

Start the standard transaction in Session A as synthetic lawyer 03, then run:

```sql
set local role authenticated;
select set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000013', true);
select public.update_case(
  '<LAWYER_03_CASE_UUID>', 'SYNTHETIC EDITED BEFORE SUSPENSION', 'Synthetic Client 03 Updated',
  'Synthetic Court Updated', 'Synthetic Type Updated', now() + interval '21 days',
  30, 'Synthetic note committed before suspension.', 90000
);
```

Leave A open. Start the standard transaction in Session B as synthetic admin and
run `select public.admin_suspend_lawyer('11000000-0000-4000-8000-000000000013', 'Synthetic concurrency check');`.
Confirm B waits, `COMMIT;` A, then `COMMIT;` B after it returns. The edit
committed before suspension.

### Suspension obtains the account locks first

Start the standard transaction in Session A as admin and call
`select public.admin_suspend_lawyer('11000000-0000-4000-8000-000000000014', 'Synthetic concurrency check');`;
leave A open. Start the standard transaction in Session B as synthetic lawyer
04 and call `update_case` on `<LAWYER_04_CASE_UUID>` using the same proposed
edited values shown above. Confirm B waits, commit A, then roll back B after the
expected SQLSTATE `42501`; no post-suspension case change should persist.

After each scenario, verify status, request state, notification count and case
values from a separate read-only query. Each lawyer is used once; never undo a
successful suspension by directly editing role or credential rows.

## Case-sharing withdrawal versus suspension

Use synthetic lawyers 05 and 06, their accepted requests and explicitly shared
cases. Suspension changes credential status but does not deactivate the account.
Case-sharing revocation is allowed while suspended or consent is outdated; it
returns no private case data.

### Withdrawal obtains account locks first

Start the standard transaction in Session A as synthetic lawyer 05, then run:

```sql
set local role authenticated;
select set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000015', true);
select public.withdraw_case_sharing('<LAWYER_05_CASE_UUID>');
```

Leave A open. Start the standard transaction in Session B as synthetic admin,
then run:

```sql
set local role authenticated;
select set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000002', true);
select public.admin_suspend_lawyer('11000000-0000-4000-8000-000000000015', 'Synthetic concurrency check');
```

Once B is confirmed blocked, `COMMIT;` A, then `COMMIT;` B after it returns.

Expected: suspension waits for revocation, then completes. The share has one
withdrawal timestamp and one client notification; its last projection and
the existing shared projection remains readable to the client. This fixture has
no case-update rows; preservation of previously shared updates is covered by the
completed pgTAP suite rather than these concurrency scenarios.

### Suspension obtains account locks first

Start the standard transaction in Session A as admin and leave it open after the
suspension RPC returns. Start the standard transaction in Session B as synthetic
lawyer 06, then run:

```sql
-- Session A
set local role authenticated;
select set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000002', true);
select public.admin_suspend_lawyer('11000000-0000-4000-8000-000000000016', 'Synthetic concurrency check');

-- Session B, started after Session A's suspension returns
set local role authenticated;
select set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000016', true);
select public.withdraw_case_sharing('<LAWYER_06_CASE_UUID>');
```

Once B is confirmed blocked, `COMMIT;` A, then `COMMIT;` B after it returns.

Expected: revocation waits for suspension and then succeeds because this
privacy-only operation permits suspended credentials for an active account.
The private case remains unavailable to the suspended lawyer, and the client
keeps the frozen read-only history.

Deactivated accounts remain unable to withdraw. The pgTAP suite covers that
denial plus stale-consent and suspended-account behavior. These scenarios are
manual, two-session checks and remain unexecuted.
