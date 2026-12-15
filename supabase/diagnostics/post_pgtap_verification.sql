\set ON_ERROR_STOP on
\pset pager off
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;

-- Compare to final_pretest_output.txt, captured before running the test.
SELECT md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure))
       AS consent_definition_fingerprint;
SELECT format('SELECT %L AS relation, count(*) AS rows FROM %I.%I;',
              table_schema || '.' || table_name, table_schema, table_name)
FROM information_schema.tables
WHERE table_schema IN ('public', 'app_private') AND table_type = 'BASE TABLE'
ORDER BY table_schema, table_name
\gexec
SELECT count(*) AS auth_user_rows FROM auth.users;
ROLLBACK;
