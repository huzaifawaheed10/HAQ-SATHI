-- Destructive cleanup for the explicitly allow-listed synthetic concurrency
-- fixture only. NOT RUN. Requires a separate owner cleanup approval.
\set ON_ERROR_STOP on
\if :{?target_project_ref}
  SELECT (:'target_project_ref' = 'sobgiohswfmnifhkynbu') AS _target_ok \gset
  \if :_target_ok
  \else
    \echo 'Refusing cleanup: target_project_ref must be sobgiohswfmnifhkynbu.'
    \quit 3
  \endif
\else
  \echo 'Refusing cleanup: pass -v target_project_ref=sobgiohswfmnifhkynbu.'
  \quit 3
\endif
\if :{?approve_fixture_cleanup}
  SELECT (:'approve_fixture_cleanup' = 'DELETE_ONLY_THE_EIGHT_HAQSATHI_SYNTHETIC_ACCOUNTS') AS _cleanup_ok \gset
  \if :_cleanup_ok
  \else
    \echo 'Refusing cleanup: exact separate cleanup acknowledgement is required.'
    \quit 3
  \endif
\else
  \echo 'Refusing cleanup: pass the exact separate cleanup acknowledgement.'
  \quit 3
\endif

BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';
-- Prevent fixture/application changes and Auth dependent-row inserts between
-- the guard and deletes. If any required lock is unavailable, fail closed.
DO $fixture_locks$
DECLARE v_table record;
BEGIN
  FOR v_table IN
    SELECT DISTINCT n.nspname, c.relname
    FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE c.relkind IN ('r', 'p') AND (
      n.nspname IN ('public', 'app_private')
      OR (n.nspname = 'auth' AND c.relname = 'users')
      OR (n.nspname = 'auth' AND EXISTS (
        SELECT 1 FROM pg_constraint fk
        WHERE fk.contype = 'f' AND fk.conrelid = c.oid
          AND fk.confrelid = 'auth.users'::regclass
      ))
    )
    ORDER BY n.nspname, c.relname
  LOOP
    EXECUTE format('LOCK TABLE %I.%I IN SHARE ROW EXCLUSIVE MODE', v_table.nspname, v_table.relname);
  END LOOP;
END;
$fixture_locks$;
\ir concurrency_fixture_scope_guard.sql
\ir concurrency_cleanup_exact_guard.sql

-- Delete in restrictive-FK dependency order. Every row is joined to the fixed
-- synthetic user roster, the six idempotency keys, or their generated case IDs.
DELETE FROM public.notifications
WHERE recipient_id = ANY(ARRAY[
  '11000000-0000-4000-8000-000000000001', '11000000-0000-4000-8000-000000000002',
  '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
  '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
  '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
]::uuid[]);
DELETE FROM public.case_updates
WHERE case_id IN (
  SELECT case_record.id FROM app_private.cases AS case_record
  JOIN public.consultation_requests AS request_record ON request_record.id = case_record.accepted_request_id
  WHERE request_record.citizen_id = '11000000-0000-4000-8000-000000000001'
    AND request_record.idempotency_key = ANY(ARRAY[
      '22000000-0000-4000-8000-000000000003', '22000000-0000-4000-8000-000000000004',
      '22000000-0000-4000-8000-000000000005', '22000000-0000-4000-8000-000000000006'
    ]::uuid[])
);
DELETE FROM public.case_shares
WHERE case_id IN (
  SELECT case_record.id FROM app_private.cases AS case_record
  JOIN public.consultation_requests AS request_record ON request_record.id = case_record.accepted_request_id
  WHERE request_record.citizen_id = '11000000-0000-4000-8000-000000000001'
    AND request_record.idempotency_key = ANY(ARRAY[
      '22000000-0000-4000-8000-000000000003', '22000000-0000-4000-8000-000000000004',
      '22000000-0000-4000-8000-000000000005', '22000000-0000-4000-8000-000000000006'
    ]::uuid[])
);
DELETE FROM app_private.case_private
WHERE case_id IN (
  SELECT case_record.id FROM app_private.cases AS case_record
  JOIN public.consultation_requests AS request_record ON request_record.id = case_record.accepted_request_id
  WHERE request_record.citizen_id = '11000000-0000-4000-8000-000000000001'
    AND request_record.idempotency_key = ANY(ARRAY[
      '22000000-0000-4000-8000-000000000003', '22000000-0000-4000-8000-000000000004',
      '22000000-0000-4000-8000-000000000005', '22000000-0000-4000-8000-000000000006'
    ]::uuid[])
);
DELETE FROM app_private.cases
WHERE accepted_request_id IN (
  SELECT id FROM public.consultation_requests
  WHERE citizen_id = '11000000-0000-4000-8000-000000000001'
    AND idempotency_key = ANY(ARRAY[
      '22000000-0000-4000-8000-000000000003', '22000000-0000-4000-8000-000000000004',
      '22000000-0000-4000-8000-000000000005', '22000000-0000-4000-8000-000000000006'
    ]::uuid[])
);
DELETE FROM public.request_articles
WHERE request_id IN (
  SELECT id FROM public.consultation_requests
  WHERE citizen_id = '11000000-0000-4000-8000-000000000001'
    AND idempotency_key = ANY(ARRAY[
      '22000000-0000-4000-8000-000000000001', '22000000-0000-4000-8000-000000000002',
      '22000000-0000-4000-8000-000000000003', '22000000-0000-4000-8000-000000000004',
      '22000000-0000-4000-8000-000000000005', '22000000-0000-4000-8000-000000000006'
    ]::uuid[])
);
DELETE FROM public.consultation_requests
WHERE citizen_id = '11000000-0000-4000-8000-000000000001'
  AND idempotency_key = ANY(ARRAY[
    '22000000-0000-4000-8000-000000000001', '22000000-0000-4000-8000-000000000002',
    '22000000-0000-4000-8000-000000000003', '22000000-0000-4000-8000-000000000004',
    '22000000-0000-4000-8000-000000000005', '22000000-0000-4000-8000-000000000006'
  ]::uuid[]);
DELETE FROM app_private.audit_events
WHERE actor_id = '11000000-0000-4000-8000-000000000002'
  AND action IN ('lawyer_application_approve', 'lawyer_suspended')
  AND target_type = 'lawyer'
  AND target_id = ANY(ARRAY[
    '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
    '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
    '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
  ]::text[]);
DELETE FROM app_private.lawyer_credentials
WHERE lawyer_user_id = ANY(ARRAY[
  '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
  '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
  '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
]::uuid[]);
DELETE FROM public.lawyer_practice_areas
WHERE lawyer_user_id = ANY(ARRAY[
  '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
  '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
  '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
]::uuid[]);
DELETE FROM public.lawyer_languages
WHERE lawyer_user_id = ANY(ARRAY[
  '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
  '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
  '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
]::uuid[]);
DELETE FROM public.lawyer_courts
WHERE lawyer_user_id = ANY(ARRAY[
  '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
  '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
  '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
]::uuid[]);
DELETE FROM public.lawyer_public_profiles
WHERE user_id = ANY(ARRAY[
  '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
  '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
  '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
]::uuid[]);
DELETE FROM public.consent_acceptances
WHERE user_id = ANY(ARRAY[
  '11000000-0000-4000-8000-000000000001', '11000000-0000-4000-8000-000000000002',
  '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
  '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
  '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
]::uuid[]);
DELETE FROM app_private.user_contacts
WHERE user_id = ANY(ARRAY[
  '11000000-0000-4000-8000-000000000001', '11000000-0000-4000-8000-000000000002',
  '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
  '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
  '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
]::uuid[]);
DELETE FROM app_private.account_roles
WHERE user_id = ANY(ARRAY[
  '11000000-0000-4000-8000-000000000001', '11000000-0000-4000-8000-000000000002',
  '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
  '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
  '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
]::uuid[]);
DELETE FROM public.profiles
WHERE user_id = ANY(ARRAY[
  '11000000-0000-4000-8000-000000000001', '11000000-0000-4000-8000-000000000002',
  '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
  '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
  '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
]::uuid[]);
DELETE FROM auth.users
WHERE id = ANY(ARRAY[
  '11000000-0000-4000-8000-000000000001', '11000000-0000-4000-8000-000000000002',
  '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
  '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
  '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
]::uuid[]);

DO $cleanup_result$
DECLARE
  v_table record;
  v_rows bigint;
BEGIN
  FOR v_table IN
    SELECT table_schema, table_name
    FROM information_schema.tables
    WHERE table_schema IN ('public', 'app_private') AND table_type = 'BASE TABLE'
  LOOP
    EXECUTE format('SELECT count(*) FROM %I.%I', v_table.table_schema, v_table.table_name)
      INTO v_rows;
    IF v_rows <> 0 THEN
      RAISE EXCEPTION 'Cleanup did not restore zero rows: %.% has % rows',
        v_table.table_schema, v_table.table_name, v_rows;
    END IF;
  END LOOP;
  IF (SELECT count(*) FROM auth.users) <> 0 THEN
    RAISE EXCEPTION 'Cleanup did not restore zero Auth users';
  END IF;
  IF md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure))
       <> 'a721bc9eb13339e3c7e3db8c2fc81a7e' THEN
    RAISE EXCEPTION 'Consent function changed during cleanup';
  END IF;
END;
$cleanup_result$;

COMMIT;
