# Concurrency verification results

The six owner-approved coordinated scenarios passed on the isolated development
project `haqsathi-app` (`sobgiohswfmnifhkynbu`). Each journal records two
transaction backend PIDs, B waiting on A, A's commit and B's resulting outcome.
Each scenario also had an independent read-only post-run verification. The
initial manual Scenario 01 attempt timed out and was rolled back; its separately
approved coordinated retry passed.

| Scenario | Observed ordering and outcome | Waiting / blocking PIDs | Saved event journal in `supabase/diagnostics/` |
|---|---|---|---|
| 01 | Acceptance commits, then suspension commits; request remains accepted. | 129850 / 129854 | `concurrency_01_2026-12-15T19-55-47-155Z_5988_output.txt` |
| 02 | Suspension commits; competing acceptance fails `42501`; request is cancelled and one cancellation notice exists. | 130644 / 130631 | `concurrency_02_2026-12-15T20-05-03-711Z_15908_output.txt` |
| 03 | Case edit commits, then suspension commits; `Synthetic Type Updated` remains. | 130631 / 130736 | `concurrency_03_2026-12-15T20-10-39-678Z_18844_output.txt` |
| 04 | Suspension commits; competing edit fails `42501`; `Synthetic Case Type` remains. | 130736 / 131498 | `concurrency_04_2026-12-15T20-16-14-509Z_18260_output.txt` |
| 05 | Sharing withdrawal commits, then suspension commits; one withdrawal notice exists and the citizen can read the unchanged shared snapshot. | 132260 / 132264 | `concurrency_05_2026-12-15T20-22-57-737Z_14072_output.txt` |
| 06 | Suspension commits, then the still-active suspended lawyer's withdrawal succeeds and commits; one withdrawal notice exists and the citizen can read the unchanged shared snapshot. | 132375 / 132381 | `concurrency_06_2026-12-15T20-33-39-110Z_18288_output.txt` |

The expected `42501` subprocess exits in 02 and 04 are recorded as exit 3;
their aborted transactions disconnected. Each coordinator reported its state
verifier passing. The final independent read-only check reported all six
`scenario_state_matches` values true, checked per-scenario audit and notification
counts, the fixture scope guard, citizen access to both shared snapshots and
denial of private case access for all six suspended lawyers. Its transactions
ended in `ROLLBACK` and its native exit code was 0. The local Git-ignored
`scenario_06_pre_run_verification_output.txt` and
`scenario_06_post_run_verification_output.txt` contain the detailed checks;
the journals above are structured coordinator events, not full session transcripts.

For Scenario 06, the before and after shared-snapshot fingerprint was
`af28cbe399f55b29241000651c41f071`, excluding the intentionally changed
withdrawal timestamp. The latter was `2026-12-15 20:33:45.27022+00` and passed
the checked bounds; commit ordering is established by the event journal, not
inferred from that timestamp. The accepted request and case participants remain
linked, and the lawyer is suspended, unlisted and still account-active.

Final committed synthetic state: eight Auth users (one citizen, one admin,
six lawyers), eight consent receipts, six suspended/unlisted lawyers, five
accepted and one cancelled consultation, four cases, two withdrawn shares, no
active shares or case updates, 22 notifications and 12 audit events. Each
lawyer has one approval and one suspension audit event; there is one withdrawal
notice for each of scenarios 05 and 06. The consent function fingerprint
remains `a721bc9eb13339e3c7e3db8c2fc81a7e`.

These are six controlled executions, not stress tests or a proof of all
possible schedules. Scenarios 05 and 06 contained no earlier case updates and
no later case edits, so snapshot equality does not independently establish
preservation of earlier updates or freezing against later edits; the passed
212-assertion pgTAP suite covers related sequential behavior. Synthetic records
remained committed at this checkpoint. Their later separately approved cleanup
is documented below; do not reset or broadly delete the database.

The owner subsequently approved and executed the guarded cleanup. All synthetic
fixtures, including the identified synthetic audit events, were removed; the
zero-row and platform/catalog preservation checks passed. The counts above
describe the historical state immediately before cleanup. See
`../../docs/DATABASE_FOUNDATION_REPORT.md`.
