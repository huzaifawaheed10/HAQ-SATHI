-- Read-only, count-only baseline check. Target is selected by the owner via
-- PGHOST/PGUSER; never point this file at the protected project.
\set ON_ERROR_STOP on

BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;

SELECT current_database() AS database_name,
       current_user AS database_role,
       inet_server_addr() AS server_address,
       inet_server_port() AS server_port,
       current_setting('server_version') AS server_version,
       current_setting('application_name') AS application_name;

DO $baseline$
DECLARE
  v_table record;
  v_rows bigint;
  v_table_count integer := 0;
BEGIN
  FOR v_table IN
    SELECT table_schema, table_name
    FROM information_schema.tables
    WHERE table_schema IN ('public', 'app_private')
      AND table_type = 'BASE TABLE'
    ORDER BY table_schema, table_name
  LOOP
    v_table_count := v_table_count + 1;
    EXECUTE format('SELECT count(*) FROM %I.%I', v_table.table_schema, v_table.table_name)
      INTO v_rows;
    IF v_rows <> 0 THEN
      RAISE EXCEPTION 'Baseline is not empty: %.% has % rows',
        v_table.table_schema, v_table.table_name, v_rows;
    END IF;
  END LOOP;

  IF v_table_count <> 22 THEN
    RAISE EXCEPTION 'Expected 22 application tables, found %', v_table_count;
  END IF;

  IF (SELECT count(*) FROM auth.users) <> 0 THEN
    RAISE EXCEPTION 'Baseline is not empty: auth.users has rows';
  END IF;

  IF md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure))
       <> 'a721bc9eb13339e3c7e3db8c2fc81a7e' THEN
    RAISE EXCEPTION 'Consent-function fingerprint differs from the verified baseline';
  END IF;
END;
$baseline$;

SELECT format(
  'SELECT %L AS relation, count(*) AS rows FROM %I.%I;',
  table_schema || '.' || table_name, table_schema, table_name
)
FROM information_schema.tables
WHERE table_schema IN ('public', 'app_private')
  AND table_type = 'BASE TABLE'
ORDER BY table_schema, table_name
\gexec

SELECT count(*) AS auth_user_rows FROM auth.users;
SELECT md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure))
  AS consent_function_fingerprint;

ROLLBACK;
