-- Read-only check of the Auth platform row-count baseline after fixture cleanup.
\set ON_ERROR_STOP on
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
DO $platform_baseline$
DECLARE v_table record; v_rows bigint; v_tables integer := 0;
BEGIN
  IF (SELECT count(*) FROM auth.users) <> 0
     OR (SELECT count(*) FROM auth.schema_migrations) <> 85
     OR (SELECT count(*) FROM supabase_migrations.schema_migrations) <> 4 THEN
    RAISE EXCEPTION 'Auth users or migration metadata counts differ from the reviewed baseline';
  END IF;
  FOR v_table IN SELECT n.nspname, c.relname, c.oid FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'auth' AND c.relkind IN ('r','p')
      AND c.relname NOT IN ('users','schema_migrations')
  LOOP
    v_tables := v_tables + 1;
    IF NOT has_table_privilege(v_table.oid, 'SELECT') THEN
      RAISE EXCEPTION 'Cannot inspect auth.%', v_table.relname;
    END IF;
    EXECUTE format('SELECT count(*) FROM %I.%I', v_table.nspname, v_table.relname) INTO v_rows;
    IF v_rows <> 0 THEN RAISE EXCEPTION 'Unexpected rows in auth.%', v_table.relname; END IF;
  END LOOP;
  IF v_tables <> 25 THEN RAISE EXCEPTION 'Auth table inventory changed'; END IF;
END;
$platform_baseline$;
SELECT 'auth.schema_migrations' AS relation, count(*) AS rows,
       md5(coalesce(string_agg(to_jsonb(t)::text, E'\n' ORDER BY to_jsonb(t)::text), '')) AS digest
FROM auth.schema_migrations t
UNION ALL
SELECT 'supabase_migrations.schema_migrations', count(*),
       md5(coalesce(string_agg(to_jsonb(t)::text, E'\n' ORDER BY to_jsonb(t)::text), ''))
FROM supabase_migrations.schema_migrations t;
ROLLBACK;
