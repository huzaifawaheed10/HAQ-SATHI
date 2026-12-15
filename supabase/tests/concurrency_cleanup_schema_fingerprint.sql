-- Compare the complete output before and after cleanup. Run with -qAt.
-- This read-only catalog fingerprint is a drift detector, not a formal proof.
\set ON_ERROR_STOP on
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
WITH objects(category, item) AS (
  SELECT 'schemas', concat_ws('|', n.nspname, n.nspowner::regrole, n.nspacl)
  FROM pg_namespace n WHERE n.nspname IN ('public', 'app_private')
  UNION ALL
  SELECT 'types', concat_ws('|', n.nspname, t.typname, t.typtype, t.typcategory,
    t.typowner::regrole, t.typacl, t.typnotnull, t.typbasetype::regtype,
    t.typtypmod, t.typdefault, t.typcollation::regcollation)
  FROM pg_type t JOIN pg_namespace n ON n.oid=t.typnamespace
  WHERE n.nspname IN ('public','app_private')
  UNION ALL
  SELECT 'enum_values', concat_ws('|', n.nspname, t.typname, e.enumsortorder, e.enumlabel)
  FROM pg_enum e JOIN pg_type t ON t.oid=e.enumtypid
  JOIN pg_namespace n ON n.oid=t.typnamespace WHERE n.nspname IN ('public','app_private')
  UNION ALL
  SELECT 'relations', concat_ws('|', n.nspname, c.relname, c.relkind, c.relowner::regrole,
    c.relrowsecurity, c.relforcerowsecurity, c.relacl,
    CASE WHEN c.relkind IN ('v','m') THEN pg_get_viewdef(c.oid, true) END)
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname IN ('public', 'app_private') AND c.relkind IN ('r','p','v','m','S','f')
  UNION ALL
  SELECT 'columns', concat_ws('|', n.nspname, c.relname, a.attnum, a.attname,
    format_type(a.atttypid,a.atttypmod), a.attnotnull, a.attidentity, a.attgenerated,
    a.attacl, pg_get_expr(d.adbin,d.adrelid))
  FROM pg_attribute a JOIN pg_class c ON c.oid=a.attrelid
  JOIN pg_namespace n ON n.oid=c.relnamespace
  LEFT JOIN pg_attrdef d ON d.adrelid=a.attrelid AND d.adnum=a.attnum
  WHERE n.nspname IN ('public','app_private') AND a.attnum>0 AND NOT a.attisdropped
    AND c.relkind IN ('r','p','v','m','f')
  UNION ALL
  SELECT 'constraints', concat_ws('|', n.nspname, c.relname, con.conname,
    con.convalidated, pg_get_constraintdef(con.oid, true))
  FROM pg_constraint con JOIN pg_class c ON c.oid=con.conrelid
  JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname IN ('public','app_private')
  UNION ALL
  SELECT 'indexes', concat_ws('|', n.nspname, i.relname, pg_get_indexdef(i.oid))
  FROM pg_class i JOIN pg_namespace n ON n.oid=i.relnamespace
  WHERE n.nspname IN ('public','app_private') AND i.relkind IN ('i','I')
  UNION ALL
  SELECT 'triggers', concat_ws('|', n.nspname, c.relname, t.tgname, t.tgenabled,
    pg_get_triggerdef(t.oid, true))
  FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid
  JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname IN ('public','app_private') AND NOT t.tgisinternal
  UNION ALL
  SELECT 'policies', concat_ws('|', n.nspname, c.relname, p.polname, p.polcmd,
    p.polpermissive, p.polroles, pg_get_expr(p.polqual,p.polrelid),
    pg_get_expr(p.polwithcheck,p.polrelid))
  FROM pg_policy p JOIN pg_class c ON c.oid=p.polrelid
  JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname IN ('public','app_private')
  UNION ALL
  SELECT 'routines', concat_ws('|', n.nspname, p.oid::regprocedure, p.proowner::regrole,
    p.proacl, p.prosecdef, p.proconfig, pg_get_functiondef(p.oid))
  FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname IN ('public','app_private') AND p.prokind <> 'a'
  UNION ALL
  SELECT 'aggregate_signatures', concat_ws('|', n.nspname, p.oid::regprocedure,
    p.proowner::regrole, p.proacl, p.proconfig)
  FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname IN ('public','app_private') AND p.prokind = 'a'
  UNION ALL
  SELECT 'default_acls', concat_ws('|', d.defaclrole::regrole, n.nspname, d.defaclobjtype, d.defaclacl)
  FROM pg_default_acl d JOIN pg_namespace n ON n.oid=d.defaclnamespace
  WHERE n.nspname IN ('public','app_private')
  UNION ALL
  SELECT 'role_memberships', concat_ws('|', r.rolname, member.rolname, am.admin_option)
  FROM pg_auth_members am JOIN pg_roles r ON r.oid=am.roleid
  JOIN pg_roles member ON member.oid=am.member
  WHERE r.rolname IN ('anon','authenticated','service_role')
     OR member.rolname IN ('anon','authenticated','service_role')
  UNION ALL
  SELECT 'event_triggers', concat_ws('|', e.evtname, e.evtevent, e.evtenabled,
    e.evtowner::regrole, e.evtfoid::regprocedure, e.evttags)
  FROM pg_event_trigger e
  UNION ALL
  SELECT 'pgtap_extension', concat_ws('|', e.extname, e.extversion, n.nspname, e.extowner::regrole)
  FROM pg_extension e JOIN pg_namespace n ON n.oid=e.extnamespace WHERE e.extname='pgtap'
)
SELECT category, count(*), md5(string_agg(item, E'\n' ORDER BY item))
FROM objects GROUP BY category ORDER BY category;
ROLLBACK;
