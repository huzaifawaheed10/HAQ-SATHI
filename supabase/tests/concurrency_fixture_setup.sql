-- Creates persistent synthetic concurrency fixtures only on explicit owner
-- invocation. This file has not been run. All writes commit as one transaction.
\set ON_ERROR_STOP on
\if :{?target_project_ref}
  SELECT (:'target_project_ref' = 'sobgiohswfmnifhkynbu') AS _target_ok \gset
  \if :_target_ok
  \else
    \echo 'Refusing setup: target_project_ref must be sobgiohswfmnifhkynbu.'
    \quit 3
  \endif
\else
  \echo 'Refusing setup: pass -v target_project_ref=sobgiohswfmnifhkynbu.'
  \quit 3
\endif
\if :{?allow_persistent_fixture_setup}
  SELECT (:'allow_persistent_fixture_setup' = 'sobgiohswfmnifhkynbu') AS _setup_ok \gset
  \if :_setup_ok
  \else
    \echo 'Refusing setup: explicit development fixture acknowledgement is required.'
    \quit 3
  \endif
\else
  \echo 'Refusing setup: pass the explicit allow_persistent_fixture_setup acknowledgement.'
  \quit 3
\endif

BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '90s';

DO $baseline$
DECLARE
  v_table record;
  v_rows bigint;
  v_table_count integer := 0;
BEGIN
  FOR v_table IN
    SELECT table_schema, table_name
    FROM information_schema.tables
    WHERE table_schema IN ('public', 'app_private')
      AND table_type = 'BASE TABLE'
    ORDER BY table_schema, table_name
  LOOP
    v_table_count := v_table_count + 1;
    EXECUTE format('SELECT count(*) FROM %I.%I', v_table.table_schema, v_table.table_name)
      INTO v_rows;
    IF v_rows <> 0 THEN
      RAISE EXCEPTION 'Fixture setup requires an empty database: %.% has % rows',
        v_table.table_schema, v_table.table_name, v_rows;
    END IF;
  END LOOP;
  IF v_table_count <> 22 OR (SELECT count(*) FROM auth.users) <> 0 THEN
    RAISE EXCEPTION 'Fixture setup requires exactly 22 empty app tables and zero Auth users';
  END IF;
  IF md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure))
       <> 'a721bc9eb13339e3c7e3db8c2fc81a7e' THEN
    RAISE EXCEPTION 'Consent-function fingerprint differs from the verified baseline';
  END IF;
END;
$baseline$;

-- Match the shape used by the already-passed transaction-wrapped pgTAP suite.
-- These identities have no usable password and no role claims in user metadata.
INSERT INTO auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) VALUES
  ('11000000-0000-4000-8000-000000000001', '00000000-0000-0000-0000-000000000000',
   'authenticated', 'authenticated', 'concurrency-citizen@haqsathi.test', '', now(),
   '{"provider":"email","providers":["email"]}', '{}', now(), now()),
  ('11000000-0000-4000-8000-000000000002', '00000000-0000-0000-0000-000000000000',
   'authenticated', 'authenticated', 'concurrency-admin@haqsathi.test', '', now(),
   '{"provider":"email","providers":["email"]}', '{}', now(), now()),
  ('11000000-0000-4000-8000-000000000011', '00000000-0000-0000-0000-000000000000',
   'authenticated', 'authenticated', 'concurrency-lawyer-01@haqsathi.test', '', now(),
   '{"provider":"email","providers":["email"]}', '{}', now(), now()),
  ('11000000-0000-4000-8000-000000000012', '00000000-0000-0000-0000-000000000000',
   'authenticated', 'authenticated', 'concurrency-lawyer-02@haqsathi.test', '', now(),
   '{"provider":"email","providers":["email"]}', '{}', now(), now()),
  ('11000000-0000-4000-8000-000000000013', '00000000-0000-0000-0000-000000000000',
   'authenticated', 'authenticated', 'concurrency-lawyer-03@haqsathi.test', '', now(),
   '{"provider":"email","providers":["email"]}', '{}', now(), now()),
  ('11000000-0000-4000-8000-000000000014', '00000000-0000-0000-0000-000000000000',
   'authenticated', 'authenticated', 'concurrency-lawyer-04@haqsathi.test', '', now(),
   '{"provider":"email","providers":["email"]}', '{}', now(), now()),
  ('11000000-0000-4000-8000-000000000015', '00000000-0000-0000-0000-000000000000',
   'authenticated', 'authenticated', 'concurrency-lawyer-05@haqsathi.test', '', now(),
   '{"provider":"email","providers":["email"]}', '{}', now(), now()),
  ('11000000-0000-4000-8000-000000000016', '00000000-0000-0000-0000-000000000000',
   'authenticated', 'authenticated', 'concurrency-lawyer-06@haqsathi.test', '', now(),
   '{"provider":"email","providers":["email"]}', '{}', now(), now());

-- This privileged change is restricted to the synthetic admin UUID and requires
-- its Auth identity plus the trigger-created active citizen projection.
DO $admin_bootstrap$
DECLARE
  v_changed integer;
BEGIN
  UPDATE app_private.account_roles AS account_role
  SET role = 'admin'
  WHERE account_role.user_id = '11000000-0000-4000-8000-000000000002'
    AND account_role.role = 'citizen'
    AND account_role.is_active
    AND EXISTS (
      SELECT 1 FROM auth.users AS auth_user
      WHERE auth_user.id = account_role.user_id
        AND auth_user.email = 'concurrency-admin@haqsathi.test'
    );
  GET DIAGNOSTICS v_changed = ROW_COUNT;
  IF v_changed <> 1 THEN
    RAISE EXCEPTION 'Synthetic administrator bootstrap expected one row, changed %', v_changed;
  END IF;
END;
$admin_bootstrap$;

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000001', true);
SELECT public.record_consent_acceptance('privacy-safety-v1');
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000002', true);
SELECT public.record_consent_acceptance('privacy-safety-v1');
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000011', true);
SELECT public.record_consent_acceptance('privacy-safety-v1');
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000012', true);
SELECT public.record_consent_acceptance('privacy-safety-v1');
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000013', true);
SELECT public.record_consent_acceptance('privacy-safety-v1');
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000014', true);
SELECT public.record_consent_acceptance('privacy-safety-v1');
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000015', true);
SELECT public.record_consent_acceptance('privacy-safety-v1');
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000016', true);
SELECT public.record_consent_acceptance('privacy-safety-v1');

-- Six applicants opt into availability themselves before the admin review RPC.
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000011', true);
UPDATE public.profiles SET display_name = 'Synthetic Concurrency Lawyer 01', city = 'Synthetic Test City'
WHERE user_id = '11000000-0000-4000-8000-000000000011';
SELECT public.submit_lawyer_application('Synthetic Concurrency Lawyer 01', 'SYNTHETIC-LICENSE-01', 'SYNTHETIC TEST BAR');
UPDATE public.lawyer_public_profiles SET city = 'Synthetic Test City', available = true
WHERE user_id = '11000000-0000-4000-8000-000000000011';

SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000012', true);
UPDATE public.profiles SET display_name = 'Synthetic Concurrency Lawyer 02', city = 'Synthetic Test City'
WHERE user_id = '11000000-0000-4000-8000-000000000012';
SELECT public.submit_lawyer_application('Synthetic Concurrency Lawyer 02', 'SYNTHETIC-LICENSE-02', 'SYNTHETIC TEST BAR');
UPDATE public.lawyer_public_profiles SET city = 'Synthetic Test City', available = true
WHERE user_id = '11000000-0000-4000-8000-000000000012';

SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000013', true);
UPDATE public.profiles SET display_name = 'Synthetic Concurrency Lawyer 03', city = 'Synthetic Test City'
WHERE user_id = '11000000-0000-4000-8000-000000000013';
SELECT public.submit_lawyer_application('Synthetic Concurrency Lawyer 03', 'SYNTHETIC-LICENSE-03', 'SYNTHETIC TEST BAR');
UPDATE public.lawyer_public_profiles SET city = 'Synthetic Test City', available = true
WHERE user_id = '11000000-0000-4000-8000-000000000013';

SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000014', true);
UPDATE public.profiles SET display_name = 'Synthetic Concurrency Lawyer 04', city = 'Synthetic Test City'
WHERE user_id = '11000000-0000-4000-8000-000000000014';
SELECT public.submit_lawyer_application('Synthetic Concurrency Lawyer 04', 'SYNTHETIC-LICENSE-04', 'SYNTHETIC TEST BAR');
UPDATE public.lawyer_public_profiles SET city = 'Synthetic Test City', available = true
WHERE user_id = '11000000-0000-4000-8000-000000000014';

SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000015', true);
UPDATE public.profiles SET display_name = 'Synthetic Concurrency Lawyer 05', city = 'Synthetic Test City'
WHERE user_id = '11000000-0000-4000-8000-000000000015';
SELECT public.submit_lawyer_application('Synthetic Concurrency Lawyer 05', 'SYNTHETIC-LICENSE-05', 'SYNTHETIC TEST BAR');
UPDATE public.lawyer_public_profiles SET city = 'Synthetic Test City', available = true
WHERE user_id = '11000000-0000-4000-8000-000000000015';

SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000016', true);
UPDATE public.profiles SET display_name = 'Synthetic Concurrency Lawyer 06', city = 'Synthetic Test City'
WHERE user_id = '11000000-0000-4000-8000-000000000016';
SELECT public.submit_lawyer_application('Synthetic Concurrency Lawyer 06', 'SYNTHETIC-LICENSE-06', 'SYNTHETIC TEST BAR');
UPDATE public.lawyer_public_profiles SET city = 'Synthetic Test City', available = true
WHERE user_id = '11000000-0000-4000-8000-000000000016';

-- Approve the six synthetic applications using the approved admin workflow RPC.
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000002', true);
SELECT public.review_lawyer_application('11000000-0000-4000-8000-000000000011', 'approve', null, 'SYNTHETIC-LICENSE-01');
SELECT public.review_lawyer_application('11000000-0000-4000-8000-000000000012', 'approve', null, 'SYNTHETIC-LICENSE-02');
SELECT public.review_lawyer_application('11000000-0000-4000-8000-000000000013', 'approve', null, 'SYNTHETIC-LICENSE-03');
SELECT public.review_lawyer_application('11000000-0000-4000-8000-000000000014', 'approve', null, 'SYNTHETIC-LICENSE-04');
SELECT public.review_lawyer_application('11000000-0000-4000-8000-000000000015', 'approve', null, 'SYNTHETIC-LICENSE-05');
SELECT public.review_lawyer_application('11000000-0000-4000-8000-000000000016', 'approve', null, 'SYNTHETIC-LICENSE-06');

-- Create one stable idempotency-key request per lawyer via the citizen RPC.
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000001', true);
SELECT public.submit_consultation_request('11000000-0000-4000-8000-000000000011', 'consultation', 'Synthetic concurrency request 01', false, '22000000-0000-4000-8000-000000000001', ARRAY[]::text[]);
SELECT public.submit_consultation_request('11000000-0000-4000-8000-000000000012', 'consultation', 'Synthetic concurrency request 02', false, '22000000-0000-4000-8000-000000000002', ARRAY[]::text[]);
SELECT public.submit_consultation_request('11000000-0000-4000-8000-000000000013', 'consultation', 'Synthetic concurrency request 03', false, '22000000-0000-4000-8000-000000000003', ARRAY[]::text[]);
SELECT public.submit_consultation_request('11000000-0000-4000-8000-000000000014', 'consultation', 'Synthetic concurrency request 04', false, '22000000-0000-4000-8000-000000000004', ARRAY[]::text[]);
SELECT public.submit_consultation_request('11000000-0000-4000-8000-000000000015', 'consultation', 'Synthetic concurrency request 05', false, '22000000-0000-4000-8000-000000000005', ARRAY[]::text[]);
SELECT public.submit_consultation_request('11000000-0000-4000-8000-000000000016', 'consultation', 'Synthetic concurrency request 06', false, '22000000-0000-4000-8000-000000000006', ARRAY[]::text[]);

-- Requests 01/02 remain pending. Prepare accepted requests and cases 03–06.
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000013', true);
SELECT public.decide_consultation_request(
  (SELECT id FROM public.consultation_requests WHERE citizen_id = '11000000-0000-4000-8000-000000000001' AND idempotency_key = '22000000-0000-4000-8000-000000000003'),
  'accepted', false);
SELECT public.create_case(
  (SELECT id FROM public.consultation_requests WHERE citizen_id = '11000000-0000-4000-8000-000000000001' AND idempotency_key = '22000000-0000-4000-8000-000000000003'),
  'SYNTHETIC EDIT-FIRST CASE', 'Synthetic Client 03', 'Synthetic Court', 'Synthetic Case Type', now() + interval '14 days', 30, 'Synthetic private note for concurrency test.', 90000, 'unpaid', false);

SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000014', true);
SELECT public.decide_consultation_request(
  (SELECT id FROM public.consultation_requests WHERE citizen_id = '11000000-0000-4000-8000-000000000001' AND idempotency_key = '22000000-0000-4000-8000-000000000004'),
  'accepted', false);
SELECT public.create_case(
  (SELECT id FROM public.consultation_requests WHERE citizen_id = '11000000-0000-4000-8000-000000000001' AND idempotency_key = '22000000-0000-4000-8000-000000000004'),
  'SYNTHETIC SUSPEND-FIRST CASE', 'Synthetic Client 04', 'Synthetic Court', 'Synthetic Case Type', now() + interval '14 days', 30, 'Synthetic private note for concurrency test.', 90000, 'unpaid', false);

SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000015', true);
SELECT public.decide_consultation_request(
  (SELECT id FROM public.consultation_requests WHERE citizen_id = '11000000-0000-4000-8000-000000000001' AND idempotency_key = '22000000-0000-4000-8000-000000000005'),
  'accepted', false);
SELECT public.create_case(
  (SELECT id FROM public.consultation_requests WHERE citizen_id = '11000000-0000-4000-8000-000000000001' AND idempotency_key = '22000000-0000-4000-8000-000000000005'),
  'SYNTHETIC WITHDRAW-FIRST CASE', 'Synthetic Client 05', 'Synthetic Court', 'Synthetic Case Type', now() + interval '14 days', 30, 'Synthetic private note for concurrency test.', 90000, 'unpaid', true);

SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000016', true);
SELECT public.decide_consultation_request(
  (SELECT id FROM public.consultation_requests WHERE citizen_id = '11000000-0000-4000-8000-000000000001' AND idempotency_key = '22000000-0000-4000-8000-000000000006'),
  'accepted', false);
SELECT public.create_case(
  (SELECT id FROM public.consultation_requests WHERE citizen_id = '11000000-0000-4000-8000-000000000001' AND idempotency_key = '22000000-0000-4000-8000-000000000006'),
  'SYNTHETIC SUSPEND-WITHDRAW CASE', 'Synthetic Client 06', 'Synthetic Court', 'Synthetic Case Type', now() + interval '14 days', 30, 'Synthetic private note for concurrency test.', 90000, 'unpaid', true);

RESET ROLE;
DO $fixture_assertions$
BEGIN
  IF (SELECT count(*) FROM auth.users) <> 8
     OR (SELECT count(*) FROM public.profiles) <> 8
     OR (SELECT count(*) FROM app_private.account_roles) <> 8
     OR (SELECT count(*) FROM app_private.user_contacts) <> 8
     OR (SELECT count(*) FROM public.consent_acceptances) <> 8 THEN
    RAISE EXCEPTION 'Synthetic account bootstrap or current-consent fixture is incomplete';
  END IF;
  IF (SELECT count(*) FROM app_private.lawyer_credentials WHERE status = 'verified') <> 6
     OR (SELECT count(*) FROM app_private.account_roles WHERE role = 'lawyer' AND is_active) <> 6
     OR (SELECT count(*) FROM public.lawyer_public_profiles WHERE available AND is_listed) <> 6 THEN
    RAISE EXCEPTION 'All six lawyers must be active, verified, listed and available';
  END IF;
  IF (SELECT count(*) FROM public.consultation_requests) <> 6
     OR (SELECT count(*) FROM public.consultation_requests WHERE status = 'sent') <> 2
     OR (SELECT count(*) FROM public.consultation_requests WHERE status = 'accepted') <> 4
     OR (SELECT count(*) FROM app_private.cases) <> 4
     OR (SELECT count(*) FROM app_private.case_private) <> 4
     OR (SELECT count(*) FROM public.case_shares) <> 2 THEN
    RAISE EXCEPTION 'Expected six requests, four cases and two explicit client shares';
  END IF;
  IF (SELECT count(*) FROM app_private.audit_events) <> 6
     OR (SELECT count(*) FROM public.notifications) <> 18 THEN
    RAISE EXCEPTION 'Unexpected fixture audit or notification count';
  END IF;
  IF EXISTS (
    SELECT 1
    FROM (VALUES
      ('01_accept_first', '11000000-0000-4000-8000-000000000011'::uuid, '22000000-0000-4000-8000-000000000001'::uuid, 'sent', false, false),
      ('02_suspend_first', '11000000-0000-4000-8000-000000000012'::uuid, '22000000-0000-4000-8000-000000000002'::uuid, 'sent', false, false),
      ('03_edit_first', '11000000-0000-4000-8000-000000000013'::uuid, '22000000-0000-4000-8000-000000000003'::uuid, 'accepted', true, false),
      ('04_suspend_edit_first', '11000000-0000-4000-8000-000000000014'::uuid, '22000000-0000-4000-8000-000000000004'::uuid, 'accepted', true, false),
      ('05_withdraw_first', '11000000-0000-4000-8000-000000000015'::uuid, '22000000-0000-4000-8000-000000000005'::uuid, 'accepted', true, true),
      ('06_suspend_withdraw_first', '11000000-0000-4000-8000-000000000016'::uuid, '22000000-0000-4000-8000-000000000006'::uuid, 'accepted', true, true)
    ) AS fixture(slot, lawyer_id, idempotency_key, expected_status, has_case, expects_share)
    LEFT JOIN public.consultation_requests AS request_record
      ON request_record.citizen_id = '11000000-0000-4000-8000-000000000001'
     AND request_record.lawyer_id = fixture.lawyer_id
     AND request_record.idempotency_key = fixture.idempotency_key
    LEFT JOIN app_private.cases AS case_record
      ON case_record.accepted_request_id = request_record.id
     AND case_record.lawyer_id = fixture.lawyer_id
    LEFT JOIN public.case_shares AS share_record
      ON share_record.case_id = case_record.id
    WHERE request_record.id IS NULL
       OR request_record.status::text <> fixture.expected_status
       OR (case_record.id IS NOT NULL) IS DISTINCT FROM fixture.has_case
       OR (share_record.case_id IS NOT NULL) IS DISTINCT FROM fixture.expects_share
  ) THEN
    RAISE EXCEPTION 'A request, case, or sharing choice does not match its scenario slot';
  END IF;
END;
$fixture_assertions$;

-- The map is provisional until COMMIT completes. Its six request-to-scenario
-- and four case-to-scenario mappings were asserted immediately above.
-- Save this synthetic ID map locally; the workflow RPCs generate primary keys.
SELECT fixture.slot, request_record.id AS request_id, case_record.id AS case_id
FROM (VALUES
  ('01_accept_first', '11000000-0000-4000-8000-000000000011'::uuid, '22000000-0000-4000-8000-000000000001'::uuid),
  ('02_suspend_first', '11000000-0000-4000-8000-000000000012'::uuid, '22000000-0000-4000-8000-000000000002'::uuid),
  ('03_edit_first', '11000000-0000-4000-8000-000000000013'::uuid, '22000000-0000-4000-8000-000000000003'::uuid),
  ('04_suspend_edit_first', '11000000-0000-4000-8000-000000000014'::uuid, '22000000-0000-4000-8000-000000000004'::uuid),
  ('05_withdraw_first', '11000000-0000-4000-8000-000000000015'::uuid, '22000000-0000-4000-8000-000000000005'::uuid),
  ('06_suspend_withdraw_first', '11000000-0000-4000-8000-000000000016'::uuid, '22000000-0000-4000-8000-000000000006'::uuid)
) AS fixture(slot, lawyer_id, idempotency_key)
JOIN public.consultation_requests AS request_record
  ON request_record.citizen_id = '11000000-0000-4000-8000-000000000001'
 AND request_record.lawyer_id = fixture.lawyer_id
 AND request_record.idempotency_key = fixture.idempotency_key
LEFT JOIN app_private.cases AS case_record
  ON case_record.accepted_request_id = request_record.id
 AND case_record.lawyer_id = fixture.lawyer_id
ORDER BY fixture.slot;

COMMIT;
