# HaqSathi: Lessons Learned from the First Attempt

The old implementation must not be reused. These lessons explain what went wrong so the rebuild avoids it.

## 1. What the old implementation was

A Flutter project built in small zip "milestones" delivered by Claude: Milestone 1 (theme, shell, Ask Rights), 2 (emergency, lawyer discovery, history), 3 (sign-in by role, lawyer requests and cases, basic admin), and a Milestone 4 that was **started but never finished or delivered** (lawyer earnings and profile, settings, admin reports and content). All data was in memory. **Firebase was never connected.** The old files are untouched at their original location and not included in this rebuild package.

## 2. Process mistakes

1. **Code was never compiled.** The assistant had no Flutter SDK, so every milestone was written blind. Errors appeared only on the owner's machine. *Fix:* the new agent must run `flutter analyze`, `flutter test` and `flutter run` itself after each task.
2. **Milestone slicing frustrated the owner**, who asked for the complete project at once. *Fix:* deliver complete, tested vertical slices per phase and keep the app runnable at every step.
3. **Package versions were chosen without running `pub get`.** *Fix:* use `flutter pub add` and record resolved versions in `ARCHITECTURE.md`.
4. **The design changed several times** (green/gold prototype, a blue Material 3 restyle copied from a course repo, then the owner's own design). *Fix:* only the final HTML design file is authoritative for visuals.

## 3. Environment problems that cost time

- Commands were first given for Command Prompt while the owner used PowerShell (`%VAR%` does not work in PowerShell). *Fix:* give PowerShell commands, quote every path.
- Paths contain spaces and parentheses (`APP DEVELOPMENT (LAB)`) and the Windows user name contains spaces. *Fix:* create the project in a simple path such as `D:\dev\haqsathi`.
- `flutter create` needs an output directory argument; running it in `C:\Windows\System32` was a mistake.
- Editing `pubspec.yaml` by pasting produced **duplicate `flutter:` keys** and an invalid file. *Fix:* use `flutter pub add` and edit only the `assets:` lines.
- A multi-line PowerShell command pasted into the terminal left the shell stuck at a `>>` prompt. *Fix:* give short single-line commands or script files.
- The owner has no Android Studio and no Mac. iOS builds are impossible from Windows.

## 4. Architectural weaknesses of the old code

- Screens used in-memory providers with demo data and no repository layer; replacing it with Firebase would have required rewriting providers.
- Lawyer profile fields were mutated directly on shared objects; no immutable models or `copyWith`.
- Roles were chosen on the Sign Up screen (including Admin); there was no real authorization.
- Private case data and shared case data lived in one object, which cannot be protected by Firestore rules.
- No tests, no localization infrastructure (Urdu was a flag on cards), no offline caching beyond bundled data.

## 5. UI problems found (and the verified fixes)

- Text smaller than 10 px and buttons under 44 px: fixed by raising small sizes about 1 px and setting min height 44.
- Titles wrapped onto two lines when a header chip was wide: shorten titles ("Nearby Lawyers", "Arrest Guide", "Profile") and shorten chips ("Peshawar" instead of "GPS: Peshawar").
- Text pseudo-icons above navigation labels ("Ask" above "Rights"): replaced by outline icons.
- Large empty areas at the bottom of short screens: filled with relevant cards (tips, checklists, notes).
- The design file contained duplicate flows from repeated generation; the cleaned file is `haqsathi_design_reference_final.html`.

## 6. Content and legal issues

- Summaries and article numbers were written from memory and are unreviewed. Only 12 of the Articles in scope exist in the draft JSON.
- Helpline numbers in the design are unverified. The two in the app were checked on official pages on 2026-12-24 (`docs/review/helplines.md`).
- The design's sample data is internally inconsistent (see PRD.md section 12).

## 7. Unverified assumptions (verify before relying on them)

- Supabase phone OTP provider availability and SMS cost.
- Supabase storage, auth, realtime, database and Edge Function limits on the free plan.
- Gemini free-tier limits and the current model names.
- Facebook login requirements.
- Urdu text-to-speech voices on the target devices (Urdu `ur-PK` availability varies).

## 8. Recommendations

1. Set up the environment first and prove `flutter run -d chrome` and an Android target work before writing features.
2. Build the design system and bundled fonts first; check every screen against the design file.
3. Write domain models, repositories (with fakes) and tests before screens.
4. Verify free-tier assumptions in week one and record results in `ARCHITECTURE.md`.
5. Get a legal reviewer early; it is the slowest dependency.
6. Keep the app runnable on `main` at all times.

## 9. Additional rebuild environment notes
Previous terminal logs show Java 17 configured, wireless Android detection, SDK relocated to C:\Android\Sdk and platforms 35/36 installed. A later build reached Kotlin compilation but failed closing incremental caches. Verify actual environment anew; NDK 28.2.13676358 was required by the old build, not necessarily the new one. Cross-drive cache issue was suspected, not proven; disabling incremental compilation was suggested, not verified. Do not automatically change global settings. Use a simple project path, inspect the actual shell (CMD vs PowerShell), quote paths, and prove a fresh Android build. Do not treat browser tests as proof of Android functionality.

## 10. Resolved Windows Git ownership issue (2026-12-14)

- A workspace command-runner setup-refresh error was traced to Windows ownership/ACL on the repository `.git` directory no longer matching the owner's normal Windows account. It was not a Flutter, Dart, SQL, or project setup failure.
- The owner restored `.git` ownership/ACL to their normal account. `Get-Location` and `git status --short` then completed successfully, with the working tree clean at that checkpoint.
- If a future command runner reports access errors involving `.git`, inspect repository Git access first and have the owner restore the normal account's ownership/ACL on `.git`. Do not reset/recreate the repository, recursively change the workspace, or troubleshoot Flutter/backend tooling before verifying Git access.
- The exact ownership-restoration command was not recorded; do not invent or repeat an ACL mutation command without inspecting the machine's current owner and access state.
## Confirmed Windows build cache issue (2026-12-14)

The Kotlin incremental cache failure was caused by the project on `D:` and the default Pub cache on `C:`. The error reported that the project and cache files had different filesystem roots. Setting `PUB_CACHE` to the ignored project-local `.pub-cache/` directory, then running `flutter clean`, `flutter pub get`, and `flutter build apk --debug` resolved the failure. Keep this as a process-level setting for this workspace; do not change global Flutter or Java settings.

## Native Windows PostgreSQL test tooling (2026-12-15)

- The owner approved a native test setup without Docker or a local PostgreSQL server. Official PostgreSQL 18.7 and Strawberry Perl 5.42.3.1 portable archives were checksum-verified before extraction. Extract only PostgreSQL client executables and their DLL dependencies; confirm `postgres.exe` is absent. Install the pgTAP adapter with `cpanm TAP::Parser::SourceHandler::pgTAP` and verify both the adapter import and `pg_prove --version`.
- Keep these large, machine-local tools under the Git-ignored `supabase/.temp/native-tools/` directory. Use its `activate.cmd` for a temporary shell PATH or set PATH in the current PowerShell process. Do not modify system/user PATH or install a PostgreSQL service for this task. This machine's PowerShell execution policy blocks local `.ps1` scripts; use the `.cmd` launcher or direct process-level PATH assignments rather than weakening execution policy.
- Initial official downloads stalled at zero bytes. Short HTTP range checks against the official hosts returned data; retrying the same official release URLs completed, and both downloaded files matched their publishers' SHA-256 values. Record exact failures and checksums; never bypass integrity checks.
- A credential-free `pg_isready` check can establish only server reachability, not project identity, authorization or data state. Here the direct development endpoint returned `no response`. Do not infer that migrations or tests passed. For the authenticated check, copy the exact Session pooler host/port/user and root certificate from the intended Supabase project's dashboard, use `sslmode=verify-full`, and place the password only in a user-restricted `PGPASSFILE`. Never put database credentials in shell arguments, logs or chat. A successful connection check must query only non-sensitive metadata and confirm TLS before any test or deployment.
- At the next owner checkpoint, the owner confirmed successful Session pooler authentication and client-side TLS verification: PostgreSQL 18.7 client, PostgreSQL 17.12 server, `sslmode=verify-full`, TLS 1.3 with `TLS_AES_256_GCM_SHA384`. Treat these as owner-reported results; the command runner did not receive credentials and did not repeat the authenticated check. The earlier direct-endpoint `pg_isready` no-response result is not evidence that the Session pooler is unavailable.

## pgTAP harness and transaction rollback

- The first hosted pgTAP run stopped after 77 of 212 planned assertions. The owner reported 18 assertions with the correct SQLSTATE but mismatched error messages: in pgTAP 1.3.3, the third argument after a five-character SQLSTATE is an expected message, not a description. Use `throws_ok(sql, sqlstate, NULL, description)` when only SQLSTATE is intended; retain explicit expected messages where they are part of the requirement. See [pgTAP documentation](https://pgtap.org/documentation.html).
- A data-modifying `WITH` query must be attached to the top-level statement; nesting it inside an assertion subquery raises a PostgreSQL error. Put the CTE before the assertion `SELECT`, preserving the assertion on its returned rows.
- Set fixture IDs before reading them and ensure each assertion runs as the actor named in its description. Use an explicit TAP plan and `finish()` to surface an incomplete suite. Always check the independent post-test fingerprint and all Auth/application row counts after pgTAP, including failure cases. The first run's saved verification confirmed all zero counts and the original consent function definition.
- On the second run, 94 assertions passed before a request to the second lawyer failed: verification/listing does not imply the lawyer opted into availability, which defaults to false. Set availability through the applicant's permitted profile update before expecting requests, and fail fixture setup if the update affects no row. Check all actors' consent, role, listing, availability and workflow status in sequence; do not relax production checks to accommodate incomplete fixtures. The second post-test report again confirmed zero Auth/application rows and the original consent-function fingerprint.
- After correcting the harness and second-lawyer fixture, the owner ran all 212 pgTAP assertions successfully in 59 seconds (reported process exit 0). The independent post-test file confirmed all 22 application tables and Auth were empty and the consent-function fingerprint matched the pre-test baseline. PowerShell displayed a `NativeCommandError` wrapper around the harmless already-installed extension notice; verify the actual native exit code and TAP summary instead of treating the wrapper alone as failure. The result does not establish concurrent lock ordering, which needs separate approved two-session checks.

## Concurrency fixture and lock-test preparation (2026-12-15)

- Keep concurrency fixtures deterministic and bounded: eight fixed synthetic Auth UUIDs, six fixed request idempotency keys, and case/request IDs generated by their normal RPCs and captured in local ignored output. Assert the whole 22-table/Auth zero-row baseline and original consent fingerprint before setup; repeat the guard in the one-transaction setup script. Do not run setup twice after a commit.
- For a lock-ordering claim, keep A's transaction open after the lock-taking RPC, start B's competing RPC, and have a third read-only PostgreSQL session verify `pg_blocking_pids(B_PID)` contains `A_PID`. `pg_sleep` or a slow response alone is not blocking evidence. Use bounded lock/statement/idle transaction timeouts; roll back both sessions if blocking is not proven.
- The six committed cases create audit events and notifications. The schema's `ON DELETE RESTRICT` references mean Auth users cannot be removed first; cleanup must be an exact-ID allowlist in FK dependency order. Audit events are retained records, so even synthetic audit cleanup requires separate owner approval. A strict preview should refuse cleanup after unexpected data or a failed scenario; never broaden it or reset the project.
- In this checkpoint, only Stage A files and documentation were prepared. No fresh hosted zero-row query ran because the command process lacked the owner's development PG host/user/TLS environment. The saved third pgTAP post-test snapshot remains the last verified baseline until the owner runs the new read-only preflight.
- The owner subsequently ran a preflight that ended in `ROLLBACK` with 22 empty application tables, zero Auth users and the original consent fingerprint. Its output does not independently identify the project ref, prove client TLS or show native exit status. Verify pooler host and tenant against the development dashboard and use client `psql \conninfo` with `sslmode=verify-full`; server-side `pg_stat_ssl` describes the pooler's backend connection.
- A scenario can legitimately change a fixture value while a cleanup guard expects the original. Scope exceptions to the exact synthetic actor, citizen, request and expected new value; compare scenario outcomes with both final verification and cleanup preview. The shared guard now recognizes the case-type edit only for scenario 03. A per-scenario state query does not prove blocking or SQLSTATE; retain separate session evidence.
- Print and validate generated fixture IDs before COMMIT, but treat them as provisional until the commit acknowledgement. If a connection or output fails around COMMIT, inspect the development database read-only; never assume rollback or rerun setup. Cancel the blocked B statement and roll back B before releasing A when recovering from a failed blocking observation.
- In the first Scenario 01 attempt, the observer found the competing session already aborted instead of blocked. The psql `-L` logs included SQL statements but did not capture B's error message or SQLSTATE; do not infer lock timeout, cancellation or an authorization failure from an aborted state alone. Preserve the actual terminal error and independently rerun the read-only fixture verifier after rollback. Account for human and message delays when coordinating short lock timeouts; timing alone cannot establish the cause.
- The owner subsequently supplied B's console error: SQLSTATE `55P03`, lock timeout while attempting to lock a row in `app_private.lawyer_credentials`. The observer's later aborted-state snapshot did not prove which backend held the conflicting lock. Prepare observer polling and transaction sequencing so the observation occurs during the lock wait; do not mark a lock-order test passed from a timeout alone.
- The owner reported A later reached the `25P03` idle-in-transaction timeout and reconnected. After B's rollback, the post-rollback fixture verifier exited 0 per owner and its saved output exactly matched the original fixture report. Human message and terminal switching delays make short lock timeouts unsuitable for this workflow. A proposed coordinator runs one scenario with synchronized client processes and a separate observer; offline mock sequencing is not evidence that real PostgreSQL locking passed.
- The owner-approved coordinated Scenario 01 retry ran against the isolated development project and passed: a third connection observed B's lock wait and A's blocking PID before A committed, then B completed and committed; an independent read-only state check passed. Automated local coordination avoids waiting for human messages during open transactions. Continue to require actual per-scenario lock evidence and explicit owner approval for the next scenario.
- The separately approved Scenario 02 also passed: the observer captured B waiting on A, A committed the suspension, and B's `42501` caused its `psql` process to exit 3 and disconnect, rolling back its aborted transaction. A coordinator exit 0 and independent read-only verification established the expected cancellation, notice, audit and privacy state. A nonzero subprocess exit is expected for this denial; retain the SQLSTATE and transaction outcome rather than treating exit 3 alone as success or failure.
- The separately approved Scenario 03 passed with the lawyer's case edit committing before the administrator suspension. The saved observer record proves the administrator waited on the lawyer's backend; a separate read-only check verified the exact updated case type, accepted-request relationship, unshared status, private-table grants, citizen visibility and suspended-lawyer private-case denial. Retain both ordering evidence and post-commit RLS/state evidence; neither alone proves the complete scenario.
- The separately approved Scenario 04 passed in the opposite ordering: the observer captured the lawyer's edit waiting on the administrator's suspension, the suspension committed, and the edit returned `42501`. Independent read-only verification confirmed the original case type and values remained, privacy checks held, no case notification or share was created, and the expected suspension audit event was recorded.
- The separately approved Scenario 05 passed with the administrator waiting on a case-sharing withdrawal. Independent pre/post read-only checks compared a fingerprint of all client snapshot fields other than the withdrawal timestamp, confirmed the citizen retained access, and verified one withdrawal notice and a suspension audit event. There were no prior case-update rows or later case edits in this concurrency fixture; do not present snapshot equality alone as a test of those further history behaviors.


- Scenario 06 confirmed suspension-first withdrawal succeeds after observed blocking and preserves the client snapshot. Capture ordering from coordinator events rather than inferring it from a transactional timestamp. The final independent scope and privacy checks covered all six scenarios; committed synthetic records and audit events remain until separately authorized cleanup.
- For line-ending-safe whitespace checks, split input into lines and match only `[ \t]+$`. Test clean LF, clean CRLF, empty lines, and real trailing spaces and tabs; `\s` also matches line breaks and can cause false positives. Scenario 06 generation also requires separate source-pattern checks for pre-run and post-run files.

- Cleanup safeguards should verify exact generated notification and audit IDs and reviewed row contents, not only aggregate counts or recipients. Capture Auth child dependencies and preserve platform migration metadata. Lock the relevant tables before checking mutable state; a lock privilege inventory and read-only preview cannot establish that a destructive transaction will execute or commit. A client disconnect during commit requires read-only investigation rather than automatic retry.
- On this Windows setup, direct `.ps1` execution is blocked by execution policy. A verified `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ...` invocation limits the override to that process and does not alter machine policy.

- OAuth browser launch success is not a successful login; only a later SDK
  session event establishes authentication. Dismissing a waiting state cannot
  cancel an external browser, so later session events must still be handled.
  Control asynchronous restoration explicitly in tests instead of assuming a
  completed future will remain in its initializing state until the assertion.

- The approved atomic synthetic cleanup completed with expected DELETE counts and a recorded COMMIT. Independently compare before/after platform migration-record fingerprints as well as application schema/privilege fingerprints; checking Auth user and application row counts alone does not establish platform metadata preservation. A successful destructive operation still needs separate read-only verification and retained evidence.

# OAuth review follow-up — 17 December 2026

- A callback's exact scheme and path alone do not imply a PKCE-only response.
  Inspect the installed SDK parser and validate allowed response shapes before
  forwarding a URI. Do not log callback URLs or token-bearing parameters.
- Clearing a persisted OAuth choice is insufficient if a stateful widget still
  displays the old selection. Exercise cancellation and expiry through the UI.
- Local time-based expiry cannot physically delete data while a process is
  stopped. Distinguish logical expiry, retained bytes and platform backup rules.
- A development URL pin is not a release guard. Test the Android variant gate
  and independently prevent non-debug initialization of development services.
