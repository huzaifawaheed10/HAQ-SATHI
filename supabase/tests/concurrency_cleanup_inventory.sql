-- Read-only preparation only. No cleanup or persistent changes.
\set ON_ERROR_STOP on
\pset pager off
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
\ir concurrency_fixture_scope_guard.sql

SELECT current_user AS connection_user, current_database() AS database_name;
SELECT id, (raw_app_meta_data->>'provider') AS provider
FROM auth.users ORDER BY id;
SELECT r.id AS request_id, r.idempotency_key, r.citizen_id, r.lawyer_id,
       r.status, c.id AS case_id, (s.case_id IS NOT NULL) AS has_share,
       (s.withdrawn_at IS NOT NULL) AS share_withdrawn
FROM public.consultation_requests r
LEFT JOIN app_private.cases c ON c.accepted_request_id = r.id
LEFT JOIN public.case_shares s ON s.case_id = c.id
ORDER BY r.idempotency_key;
SELECT id, recipient_id, kind, related_id FROM public.notifications ORDER BY id;
SELECT id, actor_id, action, target_type, target_id FROM app_private.audit_events ORDER BY id;
SELECT user_id, consent_version FROM public.consent_acceptances ORDER BY user_id, consent_version;

SELECT format('SELECT %L AS relation, count(*) AS rows FROM %I.%I;',
              table_schema || '.' || table_name, table_schema, table_name)
FROM information_schema.tables
WHERE table_schema IN ('public', 'app_private') AND table_type = 'BASE TABLE'
ORDER BY table_schema, table_name
\gexec

-- Record all directly accessible Auth tables, not values or credentials.
SELECT n.nspname AS schema_name, c.relname AS table_name,
       has_table_privilege(c.oid, 'SELECT') AS can_count
FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'auth' AND c.relkind IN ('r', 'p') ORDER BY c.relname;
SELECT format('SELECT %L AS relation, count(*) AS rows FROM %I.%I;',
              n.nspname || '.' || c.relname, n.nspname, c.relname)
FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'auth' AND c.relkind IN ('r', 'p')
  AND has_table_privilege(c.oid, 'SELECT') ORDER BY c.relname
\gexec

SELECT con.conrelid::regclass AS referencing_table,
       con.confrelid::regclass AS referenced_table,
       con.conname, pg_get_constraintdef(con.oid, true) AS definition
FROM pg_constraint con
JOIN pg_class c ON c.oid = con.conrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
JOIN pg_class parent ON parent.oid = con.confrelid
JOIN pg_namespace pn ON pn.oid = parent.relnamespace
WHERE con.contype = 'f'
  AND (n.nspname IN ('public', 'app_private') OR pn.nspname IN ('public', 'app_private')
       OR (pn.nspname = 'auth' AND parent.relname = 'users'))
ORDER BY 1::text, 2::text, con.conname;
SELECT md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure)) AS consent_fingerprint;
SELECT extname, extversion, extnamespace::regnamespace AS extension_schema
FROM pg_extension WHERE extname = 'pgtap';
ROLLBACK;
