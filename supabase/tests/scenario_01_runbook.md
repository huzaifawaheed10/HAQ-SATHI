# Scenario 01: acceptance before suspension

Historical manual runbook: the first attempt timed out before blocking was
observed. The proposed machine-coordinated procedure is documented in
`concurrency_scenarios.md`. Do not retry either procedure until the owner
approves Scenario 01. The test commits the acceptance and suspension of one
synthetic lawyer in the isolated development project `sobgiohswfmnifhkynbu`.

## Expected evidence

- Session A, synthetic lawyer `11000000-0000-4000-8000-000000000011`, accepts
  request `a30dd86a-10be-473e-b2e8-42fdb611af8a` inside an open transaction.
- Session B, synthetic administrator `11000000-0000-4000-8000-000000000002`,
  attempts to suspend that lawyer and blocks until A commits.
- Observer C proves A's backend PID appears in `pg_blocking_pids(B_PID)` while
  both transactions are open.
- After A commits, B completes suspension and commits. The request is accepted,
  the lawyer is suspended/unlisted, exactly one decision notice and no
  cancellation notice exist for the request, and one suspension audit event
  exists for the lawyer. Verify these using `concurrency_scenario_verify.sql`.

## Preparation in each PowerShell window

Open three independent PowerShell windows A, B and C in the repository root.
Each needs the previously verified development session-pooler environment,
private `PGPASSFILE` and development `PGSSLROOTCERT`. Do not put credentials in
commands or output. Reconfirm the Connect details against the development
dashboard. Run the following in **each** window:

```powershell
if ($env:PGHOST -ne 'aws-1-eu-west-1.pooler.supabase.com' -or $env:PGPORT -ne '5432' -or $env:PGDATABASE -ne 'postgres' -or $env:PGUSER -ne 'postgres.sobgiohswfmnifhkynbu' -or $env:PGSSLMODE -ne 'verify-full' -or $env:PGHOSTADDR -or -not $env:PGSSLROOTCERT -or -not (Test-Path -LiteralPath $env:PGSSLROOTCERT) -or -not $env:PGPASSFILE -or -not (Test-Path -LiteralPath $env:PGPASSFILE)) { throw 'Development connection settings are incomplete or unexpected.' }; $psql = (Resolve-Path '.\supabase\.temp\native-tools\pgsql-client\bin\psql.exe').Path; & $psql -X -w -c '\conninfo'; if ($LASTEXITCODE -ne 0) { throw 'Development connection check failed.' }
```

Confirm the connection information and client-side SSL in each window. The
pooler tenant username and host must match the development dashboard. A psql
variable containing the project reference does not establish connection identity.

## Open and prepare both transactions

Start interactive psql in **A**:

```powershell
& $psql -X -w -P pager=off -L '.\supabase\diagnostics\concurrency_01_session_a_output.txt'
```

Start interactive psql in **B**:

```powershell
& $psql -X -w -P pager=off -L '.\supabase\diagnostics\concurrency_01_session_b_output.txt'
```

In **each psql prompt**, enter these commands and record its backend PID:

```sql
\set VERBOSITY verbose
BEGIN;
SET LOCAL lock_timeout = '20s';
SET LOCAL statement_timeout = '45s';
SET LOCAL idle_in_transaction_session_timeout = '120s';
SELECT pg_backend_pid();
```

Before executing either workflow, in **C's PowerShell** set the numeric PIDs
returned by A and B, replacing the two placeholders locally:

```powershell
$scenario01PidA = <A_PID>; $scenario01PidB = <B_PID>
```

## Run the ordering

In **A's psql**, enter:

```sql
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000011', true);
SELECT public.decide_consultation_request('a30dd86a-10be-473e-b2e8-42fdb611af8a', 'accepted', false);
```

Wait for the decision to return successfully; keep A's transaction open.
Immediately enter the following in **B's psql**:

```sql
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000002', true);
SELECT public.admin_suspend_lawyer('11000000-0000-4000-8000-000000000011', 'Synthetic concurrency check');
```

While B is waiting, immediately run this in **C's PowerShell**:

```powershell
& $psql -X -w -P pager=off -v ON_ERROR_STOP=1 -v "session_a_pid=$scenario01PidA" -v "session_b_pid=$scenario01PidB" -f '.\supabase\tests\concurrency_blocking_observer.sql' -o '.\supabase\diagnostics\concurrency_01_observer_output.txt'; $scenario01ObserverExit = $LASTEXITCODE; Get-Content '.\supabase\diagnostics\concurrency_01_observer_output.txt'; Write-Host "Observer exit code: $scenario01ObserverExit"
```

The B row must show `session_b_blocked_by_a` as `t` before A commits. Poll at
most once per second for ten seconds, preserving the successful observation.
If no proof appears, B returns early, or any unexpected error occurs: press
Ctrl+C in B if its statement is blocked, run `ROLLBACK;` in B, then `ROLLBACK;`
in A, and stop. If a session is unresponsive, close B first and then A; a
disconnected open transaction rolls back. Do not force a result by extending
timeouts. Preserve sanitized output.

When blocking is proven, run `COMMIT;` in **A**. Wait for B's suspension RPC to
return successfully, then run `COMMIT;` in **B**. If B errors, `ROLLBACK;` B,
stop and retain A's committed state for read-only investigation.

## Verify

After both commits, run in **C's PowerShell**:

```powershell
& $psql -X -w -P pager=off -v ON_ERROR_STOP=1 -v scenario_slot=01 -f '.\supabase\tests\concurrency_scenario_verify.sql' 2>&1 | Tee-Object -FilePath '.\supabase\diagnostics\concurrency_01_verify_output.txt'; $scenario01VerifyExit = $LASTEXITCODE; Write-Host "Scenario 01 verification exit code: $scenario01VerifyExit"
```

The verifier must report its state checks passed and exit 0. Its state result is
not proof of blocking or transaction order: preserve the observer output and A/B
logs as separate evidence. Stop after this scenario; do not run scenario 02,
delete fixtures, or perform cleanup without further instruction.
