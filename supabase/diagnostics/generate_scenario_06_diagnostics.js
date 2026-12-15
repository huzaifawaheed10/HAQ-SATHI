'use strict';

// Generate local read-only diagnostics only. Never connects to a database.
const fs = require('fs');
const path = require('path');
const dir = __dirname;
const preTarget = path.join(dir, 'scenario_06_pre_run_verification.sql');
const postTarget = path.join(dir, 'scenario_06_post_run_verification.sql');
if (fs.existsSync(preTarget) || fs.existsSync(postTarget)) throw new Error('Scenario 06 diagnostics already exist; inspect before overwriting.');
let pre = fs.readFileSync(path.join(dir, 'scenario_05_pre_run_verification.sql'), 'utf8');
let post = fs.readFileSync(path.join(dir, 'scenario_05_post_run_verification.sql'), 'utf8');

function replaceRequired(text, before, after, label) {
  if (!text.includes(before)) throw new Error(`Missing required ${label} pattern: ${before}`);
  return text.split(before).join(after);
}
function requireAbsent(text, value, label) {
  if (text.includes(value)) throw new Error(`Unexpected ${label} pattern: ${value}`);
}

// Previous-state verification is intentionally retained as a read-only include;
// it consumes the Scenario 05 snapshot hash supplied by the caller.
pre = replaceRequired(pre, '\\ir scenario_04_post_run_verification.sql', '\\ir scenario_05_post_run_verification.sql', 'pre-run include');
requireAbsent(pre, 'scenario05_snapshot_hash', 'pre-run custom variable');
post = replaceRequired(post, 'scenario05_snapshot_hash', 'scenario06_snapshot_hash', 'post-run custom variable');

for (const [before, after] of [
  ['Scenario 05', 'Scenario 06'],
  ['SCENARIO05_SNAPSHOT_HASH', 'SCENARIO06_SNAPSHOT_HASH'],
  ['e2d2897c-9ce5-49cf-b933-d5fdbedec4a8', '90be07d2-6f25-4073-84ca-b10715c008c6'],
  ['faf81a75-0d22-45d8-850d-180a91694fc2', 'fd5a6535-c6de-42f2-9ec8-c53780842df9'],
  ['22000000-0000-4000-8000-000000000005', '22000000-0000-4000-8000-000000000006'],
  ['11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'],
  ['SYNTHETIC WITHDRAW-FIRST CASE', 'SYNTHETIC SUSPEND-WITHDRAW CASE'],
  ['Synthetic Client 05', 'Synthetic Client 06'],
]) {
  pre = replaceRequired(pre, before, after, 'pre-run fixture');
  post = replaceRequired(post, before, after, 'post-run fixture');
}

for (const [before, after] of [
  ["(SELECT count(*) FROM app_private.lawyer_credentials WHERE status = 'verified') <> 1", "(SELECT count(*) FROM app_private.lawyer_credentials WHERE status = 'verified') <> 0"],
  ["(SELECT count(*) FROM app_private.lawyer_credentials WHERE status = 'suspended') <> 5", "(SELECT count(*) FROM app_private.lawyer_credentials WHERE status = 'suspended') <> 6"],
  ['(SELECT count(*) FROM public.case_shares WHERE withdrawn_at IS NULL) <> 1', '(SELECT count(*) FROM public.case_shares WHERE withdrawn_at IS NULL) <> 0'],
  ['(SELECT count(*) FROM public.case_shares WHERE withdrawn_at IS NOT NULL) <> 1', '(SELECT count(*) FROM public.case_shares WHERE withdrawn_at IS NOT NULL) <> 2'],
  ['(SELECT count(*) FROM public.notifications) <> 21', '(SELECT count(*) FROM public.notifications) <> 22'],
  ['(SELECT count(*) FROM app_private.audit_events) <> 11', '(SELECT count(*) FROM app_private.audit_events) <> 12'],
  ["(SELECT count(*) FROM public.notifications WHERE kind = 'case_sharing_withdrawn') <> 1", "(SELECT count(*) FROM public.notifications WHERE kind = 'case_sharing_withdrawn') <> 2"],
  ["(SELECT count(*) FROM app_private.audit_events WHERE action = 'lawyer_suspended') <> 5", "(SELECT count(*) FROM app_private.audit_events WHERE action = 'lawyer_suspended') <> 6"],
  ["AND r.status = 'accepted' AND c.stage = 'filed' AND s.withdrawn_at IS NOT NULL", "AND r.status = 'accepted' AND c.stage = 'filed' AND s.withdrawn_at IS NOT NULL\n      AND s.withdrawn_at >= s.shared_at AND s.withdrawn_at <= statement_timestamp()"],
  ['SELECT s.stage, s.progress_percent, (s.withdrawn_at IS NOT NULL) AS sharing_withdrawn,', 'SELECT s.stage, s.progress_percent, (s.withdrawn_at IS NOT NULL) AS sharing_withdrawn, s.withdrawn_at,'],
  ['\\set scenario_slot 05', '\\set scenario_slot 06'],
]) post = replaceRequired(post, before, after, 'post-run outcome');

post += '\n-- Final read-only cross-scenario and synthetic scope verification; no cleanup.\n\\ir ../tests/concurrency_fixture_result_verify.sql\n';

for (const stale of [
  'SCENARIO05_SNAPSHOT_HASH', 'scenario05_snapshot_hash',
  'e2d2897c-9ce5-49cf-b933-d5fdbedec4a8', 'faf81a75-0d22-45d8-850d-180a91694fc2',
  '22000000-0000-4000-8000-000000000005', '11000000-0000-4000-8000-000000000015',
  'SYNTHETIC WITHDRAW-FIRST CASE', 'Synthetic Client 05',
]) {
  requireAbsent(pre, stale, 'pre-run Scenario 05 fixture');
  requireAbsent(post, stale, 'post-run Scenario 05 fixture');
}
if ((pre.match(/scenario_05_post_run_verification\.sql/g) || []).length !== 1)
  throw new Error('Expected exactly one intentional prior-scenario verification include.');
if (/scenario_05/i.test(post)) throw new Error('Post-run file contains an unintended Scenario 05 reference.');

fs.writeFileSync(preTarget, pre, { encoding: 'utf8', flag: 'wx' });
fs.writeFileSync(postTarget, post, { encoding: 'utf8', flag: 'wx' });
console.log('Generated Scenario 06 read-only diagnostics; prior-state include retained.');
