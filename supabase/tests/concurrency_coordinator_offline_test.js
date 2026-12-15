'use strict';

// Offline simulation of coordinator control flow. No psql or network is used.
// The real SQL, pooler, RLS, locking and rollback semantics are not tested here.
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const { EventEmitter } = require('events');
const source = fs.readFileSync(path.join(__dirname, 'concurrency_coordinator.js'), 'utf8');

async function simulate(slot, mode = 'normal') {
  const commands = [];
  const events = [];
  const fakeFiles = new Map();
  let sessionB;
  let done;
  const finished = new Promise(resolve => { done = resolve; });
  const fakeFs = {
    existsSync: () => true,
    writeFileSync: name => { fakeFiles.set(name, ''); },
    appendFileSync: (name, text) => {
      fakeFiles.set(name, (fakeFiles.get(name) || '') + text);
      events.push(JSON.parse(text));
      if (text.includes('EVIDENCE_FILE')) done();
    },
  };
  function emitClose(child, code) {
    if (!child.closed) { child.closed = true; child.emit('close', code, null); }
  }
  function fakeSpawn(_exe, args, options) {
    const child = new EventEmitter();
    child.stdout = new EventEmitter();
    child.stderr = new EventEmitter();
    child.stdin = new EventEmitter();
    child.stdin.writable = true;
    child.kill = () => { emitClose(child, null); return true; };
    const label = options.env.PGAPPNAME;
    const isA = label.endsWith('-A');
    const isB = label.endsWith('-B');
    child.stdin.write = text => {
      commands.push({ label, text });
      if (text.includes('HS_READY')) {
        setImmediate(() => child.stdout.emit('data', `HS_PID=${isA ? 1001 : 1002}\nHS_READY\n`));
      } else if (text.includes('HS_A_OPERATION_DONE')) {
        setImmediate(() => child.stdout.emit('data', 'HS_A_OPERATION_DONE\n'));
      } else if (text.includes('HS_B_OPERATION_DONE')) {
        sessionB = child;
        if (mode === 'early') setImmediate(() => child.stdout.emit('data', 'HS_B_OPERATION_DONE\n'));
      } else if (text.includes('HS_A_COMMITTED')) {
        if (mode === 'uncertain_a_commit') {
          setImmediate(() => emitClose(child, 3));
        } else {
          setImmediate(() => {
            child.stdout.emit('data', 'HS_A_COMMITTED\n');
            if (['02', '04'].includes(slot)) {
              sessionB.stderr.emit('data', 'ERROR:  42501: synthetic denial\n');
              emitClose(sessionB, 3);
            } else {
              sessionB.stdout.emit('data', 'HS_B_OPERATION_DONE\n');
            }
          });
        }
      } else if (text.includes('HS_B_COMMITTED')) {
        if (mode === 'uncertain_b_commit') setImmediate(() => emitClose(child, 3));
        else setImmediate(() => child.stdout.emit('data', 'HS_B_COMMITTED\n'));
      }
      return true;
    };
    if (!isA && !isB) {
      setImmediate(() => {
        if ((label.endsWith('observer') && mode === 'observer_error')
            || (label.endsWith('precondition') && mode === 'precondition_error')
            || (label.endsWith('verify') && mode === 'verification_error')) {
          child.stderr.emit('data', 'synthetic observer failure');
          emitClose(child, 1);
        } else {
          const out = label.endsWith('precondition') ? 'HS_PRECONDITION_OK\n'
            : label.endsWith('observer') ? 'HS_BLOCKED\n'
              : args.includes('-f') ? 'Scenario state checks passed\n' : '';
          child.stdout.emit('data', out);
          emitClose(child, 0);
        }
      });
    }
    return child;
  }
  const fakeProcess = {
    argv: ['node', 'coordinator', '--scenario', slot, '--execute'],
    env: {
      PGHOST: 'aws-1-eu-west-1.pooler.supabase.com', PGPORT: '5432', PGDATABASE: 'postgres',
      PGUSER: 'postgres.sobgiohswfmnifhkynbu', PGSSLMODE: 'verify-full',
      PGSSLROOTCERT: 'mock-ca', PGPASSFILE: 'mock-pass-file',
    },
    pid: 9999,
    stdout: { write() {} },
    stderr: { write() {} },
    once() {},
    exitCode: 0,
    exit(code) { throw new Error(`unexpected process exit ${code}`); },
  };
  const context = {
    require(name) {
      if (name === 'fs') return fakeFs;
      if (name === 'child_process') return { spawn: fakeSpawn };
      return require(name);
    },
    __dirname,
    process: fakeProcess,
    console,
    setTimeout,
    clearTimeout,
    Date,
  };
  vm.runInNewContext(source, context, { filename: 'concurrency_coordinator.js' });
  await Promise.race([finished, new Promise((_, reject) => setTimeout(() => reject(new Error('Offline simulation timed out')), 5000))]);
  return { events, commands, exitCode: fakeProcess.exitCode };
}

(async () => {
  for (const slot of ['01', '02', '03', '04', '05', '06']) {
    const run = await simulate(slot);
    if (run.exitCode !== 0 || !run.events.some(x => x.event === 'BLOCKING_PROVEN') || !run.events.some(x => x.event === 'SCENARIO_PASS'))
      throw new Error(`Offline simulation failed for ${slot}`);
    const expectedDenial = ['02', '04'].includes(slot);
    if (expectedDenial !== run.events.some(x => x.event === 'B_EXPECTED_ERROR_AND_DISCONNECT'))
      throw new Error(`Offline simulation used wrong B outcome for ${slot}`);
    console.log(`PASS offline scenario ${slot} sequencing`);
  }
  for (const mode of ['precondition_error', 'early', 'observer_error', 'uncertain_a_commit', 'uncertain_b_commit', 'verification_error']) {
    const run = await simulate('01', mode);
    if (run.exitCode !== 1 || !run.events.some(x => x.event === 'STOP_INSPECT_READ_ONLY_NO_RETRY'))
      throw new Error(`Offline simulation did not stop for ${mode}`);
    if (!['uncertain_b_commit', 'verification_error'].includes(mode)
        && run.commands.some(x => x.label.endsWith('-B') && x.text.includes('COMMIT;')))
      throw new Error(`Offline simulation committed B during ${mode}`);
    if (['precondition_error', 'early', 'observer_error'].includes(mode)
        && run.commands.some(x => x.text.includes('COMMIT;')))
      throw new Error(`Offline simulation committed during ${mode}`);
    const stopped = run.events.find(x => x.event === 'STOP_INSPECT_READ_ONLY_NO_RETRY');
    if (mode === 'uncertain_a_commit' && (!stopped.aCommitAttempted || stopped.aCommitted || stopped.bCommitAttempted))
      throw new Error('Offline simulation did not mark A commit as uncertain');
    if (mode === 'uncertain_b_commit' && (!stopped.aCommitted || !stopped.bCommitAttempted || stopped.bCommitted))
      throw new Error('Offline simulation did not mark B commit as uncertain');
    if (mode === 'verification_error' && (!stopped.aCommitted || !stopped.bCommitted))
      throw new Error('Offline simulation lost committed state when verification failed');
    console.log(`PASS offline stop on ${mode}`);
  }
})().catch(error => { console.error(error.stack); process.exitCode = 1; });
