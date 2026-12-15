\set ON_ERROR_STOP on
\pset pager off
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;

-- Verify the target in the dashboard and connection settings before running.
SELECT current_database() AS database_name, current_user AS database_user,
       current_setting('server_version') AS server_version,
       current_setting('search_path') AS session_search_path;

-- All application routine definitions, signatures and configuration for
-- comparison to the migration source. The unrelated event trigger is excluded.
SELECT n.nspname AS schema_name, p.proname AS routine_name,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       p.prosecdef AS security_definer, p.proconfig,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname IN ('public', 'app_private')
  AND p.prokind = 'f'
  AND NOT (n.nspname = 'public' AND p.proname = 'rls_auto_enable')
ORDER BY n.nspname, p.proname, pg_get_function_identity_arguments(p.oid);

-- A stable pre/post fingerprint for the temporarily replaced function.
SELECT md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure))
         AS consent_definition_fingerprint;

SELECT name, default_version, installed_version
FROM pg_available_extensions WHERE name = 'pgtap';
SELECT nspname AS extension_schema,
       has_schema_privilege(current_user, oid, 'USAGE') AS current_user_can_use,
       has_schema_privilege(current_user, oid, 'CREATE') AS current_user_can_create
FROM pg_namespace WHERE nspname = 'extensions';

-- Counts only: no application records or Auth identity data are returned.
SELECT format('SELECT %L AS relation, count(*) AS rows FROM %I.%I;',
              table_schema || '.' || table_name, table_schema, table_name)
FROM information_schema.tables
WHERE table_schema IN ('public', 'app_private') AND table_type = 'BASE TABLE'
ORDER BY table_schema, table_name
\gexec
SELECT count(*) AS auth_user_rows FROM auth.users;
ROLLBACK;
