#!/usr/bin/env node
'use strict';

// Owner-run development test coordinator. This file is deliberately inert
// unless given a single explicit --scenario NN --execute invocation.
// No credentials, connection strings, or auth tokens are accepted as arguments.
const { spawn } = require('child_process');
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..', '..');
const psql = path.join(root, 'supabase', '.temp', 'native-tools', 'pgsql-client', 'bin', 'psql.exe');
const verifyFile = path.join(root, 'supabase', 'tests', 'concurrency_scenario_verify.sql');
const diagnostics = path.join(root, 'supabase', 'diagnostics');
const admin = '11000000-0000-4000-8000-000000000002';
const citizen = '11000000-0000-4000-8000-000000000001';
const fixtures = {
  '01': ['11000000-0000-4000-8000-000000000011', 'a30dd86a-10be-473e-b2e8-42fdb611af8a', null],
  '02': ['11000000-0000-4000-8000-000000000012', '2f6d02ff-09cf-447a-92f6-9ae2ae385263', null],
  '03': ['11000000-0000-4000-8000-000000000013', '83008cbc-454e-47ee-9cf7-91cb1eb1bc65', '794dd686-b939-4d75-a996-840ccdd22a33'],
  '04': ['11000000-0000-4000-8000-000000000014', '7354f6ae-17a1-40e4-9f25-2cb1b0128fcd', '21b59b0a-2b70-4a27-93e5-369971911cac'],
  '05': ['11000000-0000-4000-8000-000000000015', 'faf81a75-0d22-45d8-850d-180a91694fc2', 'e2d2897c-9ce5-49cf-b933-d5fdbedec4a8'],
  '06': ['11000000-0000-4000-8000-000000000016', 'fd5a6535-c6de-42f2-9ec8-c53780842df9', '90be07d2-6f25-4073-84ca-b10715c008c6'],
};
const descriptions = {
  '01': 'accept request, then suspend', '02': 'suspend, then reject acceptance',
  '03': 'edit case, then suspend', '04': 'suspend, then reject case edit',
  '05': 'withdraw sharing, then suspend', '06': 'suspend, then withdraw sharing',
};
const sqlQuote = s => `'${s.replace(/'/g, "''")}'`;
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));
let journal;
let activeA, activeB;
for (const signal of ['SIGINT', 'SIGTERM']) {
  process.once(signal, () => {
    if (activeB) activeB.terminate();
    if (activeA) activeA.terminate();
    try { record('INTERRUPTED_INSPECT_READ_ONLY_NO_RETRY', { signal, commitOutcome: 'inspect journal and database' }); } catch (_) { /* Still terminate children. */ }
    process.exit(signal === 'SIGINT' ? 130 : 143);
  });
}
function record(event, extra = {}) {
  const item = { at: new Date().toISOString(), event, ...extra };
  if (journal) fs.appendFileSync(journal, JSON.stringify(item) + '\n', 'utf8');
  process.stdout.write(`${event}\n`);
}
function checkEnvironment() {
  const expected = { PGHOST: 'aws-1-eu-west-1.pooler.supabase.com', PGPORT: '5432',
    PGDATABASE: 'postgres', PGUSER: 'postgres.sobgiohswfmnifhkynbu', PGSSLMODE: 'verify-full' };
  for (const [name, value] of Object.entries(expected)) {
    if (process.env[name] !== value) throw new Error(`Unexpected or missing ${name}; check development connection settings.`);
  }
  if (process.env.PGHOSTADDR) throw new Error('PGHOSTADDR must be unset.');
  if (!process.env.PGSSLROOTCERT || !fs.existsSync(process.env.PGSSLROOTCERT)) throw new Error('Development CA file is unavailable.');
  if (!process.env.PGPASSFILE || !fs.existsSync(process.env.PGPASSFILE)) throw new Error('Private PGPASSFILE is unavailable.');
  if (!fs.existsSync(psql) || !fs.existsSync(verifyFile) || !fs.existsSync(diagnostics)) throw new Error('Required local psql, verifier, or diagnostics directory is missing.');
}

const commonArgs = ['-X', '-w', '-q', '-A', '-t', '-P', 'pager=off', '-v', 'ON_ERROR_STOP=1',
  '-h', 'aws-1-eu-west-1.pooler.supabase.com', '-p', '5432', '-U', 'postgres.sobgiohswfmnifhkynbu', '-d', 'postgres'];
function oneShot(args, label, timeoutMs = 10000) {
  return new Promise((resolve, reject) => {
    const child = spawn(psql, [...commonArgs, ...args], {
      cwd: root, env: { ...process.env, PGAPPNAME: `haqsathi-concurrency-${label}` }, windowsHide: true,
      stdio: ['ignore', 'pipe', 'pipe'], timeout: timeoutMs,
    });
    let out = '', err = '';
    child.stdout.on('data', d => { out += d.toString(); });
    child.stderr.on('data', d => { err += d.toString(); });
    child.on('error', reject);
    child.on('close', (code, signal) => resolve({ code, signal, out, err }));
  });
}
class Session {
  constructor(label) {
    this.label = label;
    this.child = spawn(psql, commonArgs, {
      cwd: root, env: { ...process.env, PGAPPNAME: `haqsathi-concurrency-${label}` },
      windowsHide: true, stdio: ['pipe', 'pipe', 'pipe'],
    });
    this.lines = [];
    this.stderr = '';
    this.buffer = '';
    this.closed = false;
    this.exitCode = null;
    this.child.stdout.on('data', data => {
      this.buffer += data.toString();
      const pieces = this.buffer.split(/\r?\n/);
      this.buffer = pieces.pop();
      for (const line of pieces) this.lines.push(line.trim());
    });
    this.child.stderr.on('data', data => { this.stderr += data.toString(); });
    this.child.on('error', error => { this.stderr += `\n${error.message}`; this.closed = true; });
    this.child.on('close', code => { this.closed = true; this.exitCode = code; });
    this.child.stdin.on('error', error => { this.stderr += `\nstdin: ${error.message}`; });
  }
  send(text) {
    if (this.closed || !this.child.stdin.writable) throw new Error(`Session ${this.label} is closed.`);
    this.child.stdin.write(text + '\n');
  }
  async waitFor(marker, timeoutMs = 15000) {
    const end = Date.now() + timeoutMs;
    while (Date.now() < end) {
      if (this.lines.includes(marker)) return;
      if (this.closed) throw new Error(`Session ${this.label} exited ${this.exitCode}; ${this.stderr.trim()}`);
      await sleep(25);
    }
    throw new Error(`Session ${this.label} did not return ${marker} before its deadline.`);
  }
  async prepare(actor) {
    this.send(`\\set VERBOSITY verbose\nBEGIN;\nSET LOCAL lock_timeout='45s';\nSET LOCAL statement_timeout='60s';\nSET LOCAL idle_in_transaction_session_timeout='120s';\nSET LOCAL ROLE authenticated;\nSELECT set_config('request.jwt.claim.sub', ${sqlQuote(actor)}, true);\nSELECT 'HS_PID=' || pg_backend_pid()::text;\n\\echo HS_READY`);
    await this.waitFor('HS_READY');
    const line = this.lines.find(x => /^HS_PID=\d+$/.test(x));
    if (!line) throw new Error(`Session ${this.label} did not return its transaction backend PID.`);
    return Number(line.slice('HS_PID='.length));
  }
  terminate() {
    // A killed psql client disconnects; any transaction still open rolls back.
    if (!this.closed) this.child.kill();
  }
}

function actions(slot) {
  const [lawyer, request, caseId] = fixtures[slot];
  const suspend = `SELECT public.admin_suspend_lawyer(${sqlQuote(lawyer)}, 'Synthetic concurrency check');`;
  const accept = `SELECT public.decide_consultation_request(${sqlQuote(request)}, 'accepted', false);`;
  const edit = `SELECT public.update_case(${sqlQuote(caseId || '')}, 'SYNTHETIC EDITED BEFORE SUSPENSION', 'Synthetic Client 03 Updated', 'Synthetic Court Updated', 'Synthetic Type Updated', now() + interval '21 days', 30, 'Synthetic note committed before suspension.', 90000);`;
  const withdraw = `SELECT public.withdraw_case_sharing(${sqlQuote(caseId || '')});`;
  switch (slot) {
    case '01': return { aActor: lawyer, a: accept, bActor: admin, b: suspend, bError: null };
    case '02': return { aActor: admin, a: suspend, bActor: lawyer, b: accept, bError: '42501' };
    case '03': return { aActor: lawyer, a: edit, bActor: admin, b: suspend, bError: null };
    case '04': return { aActor: admin, a: suspend, bActor: lawyer, b: edit, bError: '42501' };
    case '05': return { aActor: lawyer, a: withdraw, bActor: admin, b: suspend, bError: null };
    case '06': return { aActor: admin, a: suspend, bActor: lawyer, b: withdraw, bError: null };
    default: throw new Error('Unknown scenario');
  }
}

function preconditionSql(slot) {
  const [lawyer, request, caseId] = fixtures[slot];
  const expectedStatus = ['01', '02'].includes(slot) ? 'sent' : 'accepted';
  const expectedCaseTitle = {
    '03': 'SYNTHETIC EDIT-FIRST CASE', '04': 'SYNTHETIC SUSPEND-FIRST CASE',
    '05': 'SYNTHETIC WITHDRAW-FIRST CASE', '06': 'SYNTHETIC SUSPEND-WITHDRAW CASE',
  }[slot];
  const caseCheck = !caseId
    ? `NOT EXISTS (SELECT 1 FROM app_private.cases c WHERE c.accepted_request_id = r.id)`
    : `EXISTS (SELECT 1 FROM app_private.cases c JOIN app_private.case_private p ON p.case_id=c.id WHERE c.id=${sqlQuote(caseId)}::uuid AND c.accepted_request_id=r.id AND c.lawyer_id=r.lawyer_id AND c.selected_citizen_id=r.citizen_id AND c.title=${sqlQuote(expectedCaseTitle)} AND c.court='Synthetic Court' AND c.case_type='Synthetic Case Type' AND c.hearing_at=c.created_at + interval '14 days' AND c.stage='filed' AND p.client_name=${sqlQuote(`Synthetic Client ${slot}`)} AND p.notes='Synthetic private note for concurrency test.' AND p.reminder_minutes=30 AND p.payment_status='unpaid' AND p.fee_amount_paisa=90000) AND ` +
      (['05', '06'].includes(slot)
        ? `EXISTS (SELECT 1 FROM public.case_shares s WHERE s.case_id=${sqlQuote(caseId)}::uuid AND s.lawyer_user_id=r.lawyer_id AND s.citizen_id=r.citizen_id AND s.title=${sqlQuote(expectedCaseTitle)} AND s.court='Synthetic Court' AND s.stage='filed' AND s.withdrawn_at IS NULL)`
        : `NOT EXISTS (SELECT 1 FROM public.case_shares s WHERE s.case_id=${sqlQuote(caseId)}::uuid)`);
  return `SELECT CASE WHEN EXISTS (
    SELECT 1 FROM public.consultation_requests r
    JOIN app_private.account_roles lr ON lr.user_id=r.lawyer_id
    JOIN app_private.lawyer_credentials lc ON lc.lawyer_user_id=r.lawyer_id
    JOIN public.lawyer_public_profiles lp ON lp.user_id=r.lawyer_id
    WHERE r.id=${sqlQuote(request)}::uuid AND r.citizen_id=${sqlQuote(citizen)}::uuid
      AND r.lawyer_id=${sqlQuote(lawyer)}::uuid AND r.status=${sqlQuote(expectedStatus)}
      AND r.idempotency_key=${sqlQuote(`22000000-0000-4000-8000-0000000000${slot}`)}::uuid
      AND r.description=${sqlQuote(`Synthetic concurrency request ${slot}`)}
      AND NOT r.citizen_shares_phone AND NOT r.lawyer_shares_phone
      AND lr.role='lawyer' AND lr.is_active AND lc.status='verified'
      AND lc.reviewed_by=${sqlQuote(admin)}::uuid AND lc.submitted_license=lc.verified_license
      AND lp.is_listed AND lp.available
      AND EXISTS (SELECT 1 FROM public.consent_acceptances x WHERE x.user_id=r.lawyer_id AND x.consent_version=app_private.current_consent_version())
      AND EXISTS (SELECT 1 FROM public.consent_acceptances x WHERE x.user_id=r.citizen_id AND x.consent_version=app_private.current_consent_version())
      AND (SELECT count(*) FROM public.notifications n WHERE n.kind='consultation_received' AND n.related_id=r.id AND n.recipient_id=r.lawyer_id)=1
      AND (SELECT count(*) FROM public.notifications n WHERE n.kind='consultation_decided' AND n.related_id=r.id AND n.recipient_id=r.citizen_id)=${expectedStatus === 'accepted' ? 1 : 0}
      AND NOT EXISTS (SELECT 1 FROM public.notifications n WHERE n.kind='consultation_cancelled' AND n.related_id=r.id)
      AND NOT EXISTS (SELECT 1 FROM app_private.audit_events e WHERE e.action='lawyer_suspended' AND e.target_type='lawyer' AND e.target_id=r.lawyer_id::text)
      AND ${caseCheck}
    ) AND EXISTS (SELECT 1 FROM app_private.account_roles a WHERE a.user_id=${sqlQuote(admin)}::uuid AND a.role='admin' AND a.is_active)
      AND EXISTS (SELECT 1 FROM public.consent_acceptances x WHERE x.user_id=${sqlQuote(admin)}::uuid AND x.consent_version=app_private.current_consent_version())
    THEN 'HS_PRECONDITION_OK' ELSE 'HS_PRECONDITION_FAIL' END;`;
}

async function execute(slot) {
  checkEnvironment();
  const name = `concurrency_${slot}_${new Date().toISOString().replace(/[:.]/g, '-')}_${process.pid}_output.txt`;
  journal = path.join(diagnostics, name);
  fs.writeFileSync(journal, '', { encoding: 'utf8', flag: 'wx' });
  record('START', { scenario: slot, developmentRef: 'sobgiohswfmnifhkynbu' });
  let a, b, aCommitted = false, bCommitted = false, aCommitAttempted = false, bCommitAttempted = false;
  try {
    const pre = await oneShot(['-c', preconditionSql(slot)], 'precondition');
    if (pre.code !== 0 || pre.out.trim() !== 'HS_PRECONDITION_OK') throw new Error(`Read-only precondition failed; code=${pre.code}; ${pre.err.trim()}`);
    record('PRECONDITION_OK');
    const act = actions(slot);
    a = new Session(`${slot}-A`); b = new Session(`${slot}-B`);
    activeA = a; activeB = b;
    const [pidA, pidB] = await Promise.all([a.prepare(act.aActor), b.prepare(act.bActor)]);
    if (pidA === pidB) throw new Error('Sessions have the same backend PID.');
    record('TRANSACTIONS_READY', { pidA, pidB });
    a.send(`${act.a}\n\\echo HS_A_OPERATION_DONE`);
    await a.waitFor('HS_A_OPERATION_DONE');
    record('A_OPERATION_COMPLETE_TRANSACTION_OPEN');
    b.send(`${act.b}\n\\echo HS_B_OPERATION_DONE`);
    record('B_OPERATION_STARTED');
    const deadline = Date.now() + 20000;
    let observed = false;
    while (Date.now() < deadline) {
      if (b.closed || b.lines.includes('HS_B_OPERATION_DONE')) throw new Error(`B returned before blocking was observed. ${b.stderr.trim()}`);
      const query = `SELECT CASE WHEN EXISTS (SELECT 1 FROM pg_stat_activity WHERE pid=${pidB} AND wait_event_type='Lock' AND ${pidA}=ANY(pg_blocking_pids(pid))) THEN 'HS_BLOCKED' ELSE 'HS_NOT_BLOCKED' END;`;
      const observation = await oneShot(['-c', query], 'observer', 5000);
      if (observation.code !== 0) throw new Error(`Observer failed; code=${observation.code}; ${observation.err.trim()}`);
      if (observation.out.trim() === 'HS_BLOCKED') {
        if (b.closed || b.lines.includes('HS_B_OPERATION_DONE')) throw new Error('B completed before the blocking observation was retained.');
        observed = true;
        record('BLOCKING_PROVEN', { waitingPid: pidB, blockingPid: pidA, waitEventType: 'Lock' });
        break;
      }
      if (observation.out.trim() !== 'HS_NOT_BLOCKED') throw new Error('Unexpected observer output.');
      await sleep(250);
    }
    if (!observed) throw new Error('Blocking was not observed within 20 seconds.');
    aCommitAttempted = true;
    a.send('COMMIT;\n\\echo HS_A_COMMITTED');
    await a.waitFor('HS_A_COMMITTED', 10000);
    aCommitted = true;
    record('A_COMMIT_CONFIRMED');

    if (act.bError) {
      const end = Date.now() + 15000;
      while (!b.closed && !b.lines.includes('HS_B_OPERATION_DONE') && Date.now() < end) await sleep(25);
      if (!b.closed || !new RegExp(`ERROR:\\s+${act.bError}:`).test(b.stderr))
        throw new Error(`B did not exit with expected SQLSTATE ${act.bError}. ${b.stderr.trim()}`);
      record('B_EXPECTED_ERROR_AND_DISCONNECT', { sqlstate: act.bError, processExit: b.exitCode });
    } else {
      await b.waitFor('HS_B_OPERATION_DONE', 15000);
      record('B_OPERATION_COMPLETE');
      bCommitAttempted = true;
      b.send('COMMIT;\n\\echo HS_B_COMMITTED');
      await b.waitFor('HS_B_COMMITTED', 10000);
      bCommitted = true;
      record('B_COMMIT_CONFIRMED');
    }
    const verify = await oneShot(['-v', `scenario_slot=${slot}`, '-f', verifyFile], 'verify', 15000);
    if (verify.code !== 0 || !verify.out.includes('Scenario state checks passed'))
      throw new Error(`Post-commit state verification failed; code=${verify.code}; ${verify.err.trim()}`);
    record('STATE_VERIFICATION_PASSED', { exitCode: verify.code });
    record('SCENARIO_PASS');
  } catch (error) {
    // Stop the waiting client before releasing the lock holder. No COMMIT is sent
    // to a session after failure; an open transaction rolls back on disconnect.
    if (b) b.terminate();
    if (a) a.terminate();
    record('STOP_INSPECT_READ_ONLY_NO_RETRY', {
      reason: error.message, aCommitted, bCommitted, aCommitAttempted, bCommitAttempted,
      bSqlstate: b && (b.stderr.match(/ERROR:\s+([A-Z0-9]{5}):/) || [])[1] || null,
    });
    process.exitCode = 1;
  } finally {
    if (b) b.terminate();
    if (a) a.terminate();
    activeA = undefined; activeB = undefined;
    record('EVIDENCE_FILE', { file: name });
  }
}

const args = process.argv.slice(2);
if (args.length === 1 && args[0] === '--describe') {
  for (const [slot, description] of Object.entries(descriptions)) console.log(`${slot}: ${description}`);
  console.log('Description only: no database connection was attempted.');
} else if (args.length === 3 && args[0] === '--scenario' && fixtures[args[1]] && args[2] === '--execute') {
  execute(args[1]).catch(error => { console.error(error.message); process.exitCode = 1; });
} else {
  console.error('Usage: node supabase/tests/concurrency_coordinator.js --describe OR --scenario 01 --execute');
  process.exitCode = 2;
}
