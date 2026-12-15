-- Only run after the owner separately approves and completes fixture cleanup.
\set ON_ERROR_STOP on
\pset pager off
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
DO $post_cleanup$
DECLARE v_table record; v_rows bigint; v_tables integer := 0;
BEGIN
  FOR v_table IN SELECT table_schema, table_name FROM information_schema.tables
    WHERE table_schema IN ('public','app_private') AND table_type = 'BASE TABLE'
  LOOP
    v_tables := v_tables + 1;
    EXECUTE format('SELECT count(*) FROM %I.%I', v_table.table_schema, v_table.table_name) INTO v_rows;
    IF v_rows <> 0 THEN RAISE EXCEPTION 'Nonempty application table: %.%', v_table.table_schema, v_table.table_name; END IF;
  END LOOP;
  IF v_tables <> 22 OR (SELECT count(*) FROM auth.users) <> 0 THEN
    RAISE EXCEPTION 'Application table count or Auth zero-user baseline differs';
  END IF;
  IF md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure)) <> 'a721bc9eb13339e3c7e3db8c2fc81a7e' THEN
    RAISE EXCEPTION 'Consent function definition changed';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_extension e JOIN pg_namespace n ON n.oid=e.extnamespace
                 WHERE e.extname='pgtap' AND e.extversion='1.3.3' AND n.nspname='extensions') THEN
    RAISE EXCEPTION 'Expected pgTAP extension not present';
  END IF;
END;
$post_cleanup$;
SELECT 'PASS: zero Auth users and all 22 application tables; consent and pgTAP preserved' AS result;
ROLLBACK;
