\set ON_ERROR_STOP on
-- Catalog metadata only. Run on the confirmed isolated development project.
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;

-- Identify the extra routine, its owner, ACL, settings, definition and any
-- event trigger using it. A matching name alone does not establish origin.
SELECT p.oid::regprocedure AS routine, pg_get_userbyid(p.proowner) AS owner,
       p.prosecdef AS security_definer, p.proconfig, p.proacl,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.proname = 'rls_auto_enable';

SELECT e.evtname, e.evtevent, e.evtenabled, e.evttags,
       pg_get_userbyid(e.evtowner) AS owner, e.evtfoid::regprocedure AS routine
FROM pg_event_trigger e
JOIN pg_proc p ON p.oid = e.evtfoid
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.proname = 'rls_auto_enable';

-- Effective table and per-column access includes inherited and PUBLIC grants.
SELECT n.nspname AS schema_name, c.relname AS table_name, r.rolname AS role_name,
       has_table_privilege(r.oid,c.oid,'SELECT') AS can_select,
       has_table_privilege(r.oid,c.oid,'INSERT') AS can_insert,
       has_table_privilege(r.oid,c.oid,'UPDATE') AS can_update,
       has_table_privilege(r.oid,c.oid,'DELETE') AS can_delete,
       has_table_privilege(r.oid,c.oid,'TRUNCATE') AS can_truncate,
       has_table_privilege(r.oid,c.oid,'REFERENCES') AS can_reference,
       has_table_privilege(r.oid,c.oid,'TRIGGER') AS can_trigger
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
CROSS JOIN pg_roles r
WHERE n.nspname IN ('public','app_private') AND c.relkind IN ('r','p','v','m')
  AND r.rolname IN ('anon','authenticated','service_role')
ORDER BY 1,2,3;

SELECT n.nspname AS schema_name, c.relname AS table_name, a.attname AS column_name,
       r.rolname AS role_name,
       has_column_privilege(r.oid,c.oid,a.attnum,'SELECT') AS can_select,
       has_column_privilege(r.oid,c.oid,a.attnum,'INSERT') AS can_insert,
       has_column_privilege(r.oid,c.oid,a.attnum,'UPDATE') AS can_update,
       has_column_privilege(r.oid,c.oid,a.attnum,'REFERENCES') AS can_reference
FROM pg_attribute a JOIN pg_class c ON c.oid=a.attrelid
JOIN pg_namespace n ON n.oid=c.relnamespace CROSS JOIN pg_roles r
WHERE n.nspname IN ('public','app_private') AND c.relkind IN ('r','p','v','m')
  AND a.attnum > 0 AND NOT a.attisdropped
  AND r.rolname IN ('anon','authenticated','service_role')
ORDER BY 1,2,3,4;

-- Default ACLs affect objects created in the future; they are separate from
-- effective access to current objects and should be reviewed independently.
SELECT pg_get_userbyid(d.defaclrole) AS owner,
       COALESCE(n.nspname,'<global>') AS schema_name,
       d.defaclobjtype AS object_type, d.defaclacl AS acl
FROM pg_default_acl d LEFT JOIN pg_namespace n ON n.oid=d.defaclnamespace
WHERE d.defaclnamespace=0 OR n.nspname IN ('public','app_private')
ORDER BY 1,2,3;

ROLLBACK;
