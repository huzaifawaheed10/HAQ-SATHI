\set ON_ERROR_STOP on
begin read only;
-- Output contains only relation names, row counts and deterministic digests.
select format(
  'select %L || ''|'' || count(*) || ''|'' || md5(coalesce(string_agg(md5(row_to_json(t)::text), '''' order by md5(row_to_json(t)::text)), '''')) from %I.%I t;',
  n.nspname || '.' || c.relname, n.nspname, c.relname)
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where (n.nspname in ('public','app_private') and c.relkind in ('r','p'))
   or (n.nspname='auth' and c.relname='users' and c.relkind in ('r','p'))
order by n.nspname,c.relname
\gexec
select 'consent_function|' || md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure));
rollback;
