\set ON_ERROR_STOP on

-- Read-only post-deployment inventory for the isolated development database.
-- Source-derived expectations at this checkpoint: four migration versions,
-- 22 application tables (16 public, 6 app_private), 30 RLS policies, 25
-- foreign keys, 43 function definitions (24 public, 19 app_private), including
-- 38 SECURITY DEFINER functions. Compare object names and privileges as well as
-- counts. This script never reads application rows or changes database state.

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;

-- The four deployed migration versions should match the approved local files.
SELECT version
FROM supabase_migrations.schema_migrations
ORDER BY version;

-- A zero-row result means pgTAP is absent. This query does not install it.
SELECT extension.extname,
       extension.extversion,
       namespace.nspname AS extension_schema
FROM pg_extension AS extension
JOIN pg_namespace AS namespace ON namespace.oid = extension.extnamespace
WHERE extension.extname = 'pgtap';

-- Application relations and row-security settings.
SELECT namespace.nspname AS schema_name,
       relation.relname AS table_name,
       relation.relrowsecurity AS rls_enabled,
       relation.relforcerowsecurity AS force_rls
FROM pg_class AS relation
JOIN pg_namespace AS namespace ON namespace.oid = relation.relnamespace
WHERE namespace.nspname IN ('public', 'app_private')
  AND relation.relkind IN ('r', 'p')
ORDER BY namespace.nspname, relation.relname;

-- Exact RLS policies and their predicates.
SELECT schemaname,
       tablename,
       policyname,
       permissive,
       roles,
       cmd,
       qual,
       with_check
FROM pg_policies
WHERE schemaname IN ('public', 'app_private')
ORDER BY schemaname, tablename, policyname;

-- Foreign keys, including references into Supabase-managed schemas.
SELECT source_namespace.nspname AS source_schema,
       source_relation.relname AS source_table,
       constraint_row.conname AS constraint_name,
       target_namespace.nspname AS target_schema,
       target_relation.relname AS target_table,
       constraint_row.confdeltype AS delete_action_code,
       pg_get_constraintdef(constraint_row.oid) AS definition
FROM pg_constraint AS constraint_row
JOIN pg_class AS source_relation
  ON source_relation.oid = constraint_row.conrelid
JOIN pg_namespace AS source_namespace
  ON source_namespace.oid = source_relation.relnamespace
JOIN pg_class AS target_relation
  ON target_relation.oid = constraint_row.confrelid
JOIN pg_namespace AS target_namespace
  ON target_namespace.oid = target_relation.relnamespace
WHERE constraint_row.contype = 'f'
  AND source_namespace.nspname IN ('public', 'app_private')
ORDER BY source_namespace.nspname, source_relation.relname,
         constraint_row.conname;

-- Routines, identity arguments, SECURITY DEFINER status, function settings,
-- and effective execute permissions for the client/service roles.
SELECT namespace.nspname AS routine_schema,
       procedure.proname AS routine_name,
       pg_get_function_identity_arguments(procedure.oid) AS identity_arguments,
       procedure.prokind AS routine_kind,
       procedure.prosecdef AS security_definer,
       procedure.proconfig AS function_settings,
       has_function_privilege('anon', procedure.oid, 'EXECUTE') AS anon_execute,
       has_function_privilege('authenticated', procedure.oid, 'EXECUTE')
         AS authenticated_execute,
       has_function_privilege('service_role', procedure.oid, 'EXECUTE')
         AS service_role_execute
FROM pg_proc AS procedure
JOIN pg_namespace AS namespace ON namespace.oid = procedure.pronamespace
WHERE namespace.nspname IN ('public', 'app_private')
  AND procedure.prokind IN ('f', 'p')
ORDER BY namespace.nspname, procedure.proname,
         pg_get_function_identity_arguments(procedure.oid);

-- Explicit table grants on application schemas.
SELECT table_schema,
       table_name,
       grantee,
       privilege_type,
       is_grantable
FROM information_schema.table_privileges
WHERE table_schema IN ('public', 'app_private')
  AND grantee IN ('anon', 'authenticated', 'service_role')
ORDER BY table_schema, table_name, grantee, privilege_type;

-- Explicit routine grants on application schemas.
SELECT routine_schema,
       routine_name,
       specific_name,
       grantee,
       privilege_type,
       is_grantable
FROM information_schema.routine_privileges
WHERE routine_schema IN ('public', 'app_private')
  AND grantee IN ('anon', 'authenticated', 'service_role')
ORDER BY routine_schema, routine_name, specific_name, grantee, privilege_type;

-- Schema-level USAGE/CREATE access for API and service roles.
SELECT namespace.nspname AS schema_name,
       role.rolname AS role_name,
       has_schema_privilege(role.oid, namespace.oid, 'USAGE') AS can_use_schema,
       has_schema_privilege(role.oid, namespace.oid, 'CREATE') AS can_create
FROM pg_namespace AS namespace
CROSS JOIN pg_roles AS role
WHERE namespace.nspname IN ('public', 'app_private')
  AND role.rolname IN ('anon', 'authenticated', 'service_role')
ORDER BY namespace.nspname, role.rolname;

ROLLBACK;
