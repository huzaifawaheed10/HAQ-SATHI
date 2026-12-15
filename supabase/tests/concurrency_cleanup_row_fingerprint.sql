-- Synthetic app-row snapshot, outputting counts and digests only; no row contents.
\set ON_ERROR_STOP on
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL TIME ZONE 'UTC';
SET LOCAL DateStyle = 'ISO, MDY';
SET LOCAL extra_float_digits = 3;
SELECT format($query$SELECT %L, count(*), md5(coalesce(string_agg(to_jsonb(t)::text, E'\n' ORDER BY to_jsonb(t)::text), '')) FROM %I.%I t;$query$,
              table_schema || '.' || table_name, table_schema, table_name)
FROM information_schema.tables
WHERE table_schema IN ('public','app_private') AND table_type='BASE TABLE'
ORDER BY table_schema, table_name
\gexec
ROLLBACK;
