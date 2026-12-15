-- Exact generated fixture identity guard, captured from the read-only inventory.
-- Requires the accompanying broader concurrency_fixture_scope_guard.sql.
DO $exact_fixture_guard$
DECLARE v_table record; v_rows bigint;
BEGIN
  IF EXISTS (SELECT 1 FROM auth.users
             WHERE encrypted_password IS DISTINCT FROM '' OR phone IS NOT NULL
                OR aud IS DISTINCT FROM 'authenticated' OR role IS DISTINCT FROM 'authenticated'
                OR raw_user_meta_data IS DISTINCT FROM '{}'::jsonb
                OR raw_app_meta_data IS DISTINCT FROM '{"provider":"email","providers":["email"]}'::jsonb) THEN
    RAISE EXCEPTION 'Cleanup refused: an Auth identity differs from the synthetic setup';
  END IF;
  IF EXISTS (
    WITH expected(id, recipient_id, kind, related_id) AS (VALUES
      ('00e5d1b6-1af9-4d28-95bd-da1b47ffffe1'::uuid, '11000000-0000-4000-8000-000000000015'::uuid, 'lawyer_application_decided'::text, '11000000-0000-4000-8000-000000000015'::uuid),
      ('0954f001-f852-433d-be01-926cb386d57a'::uuid, '11000000-0000-4000-8000-000000000016'::uuid, 'consultation_received'::text, 'fd5a6535-c6de-42f2-9ec8-c53780842df9'::uuid),
      ('0ae94875-b6e8-4bdf-8b36-0d58d7ef62bb'::uuid, '11000000-0000-4000-8000-000000000013'::uuid, 'lawyer_application_decided'::text, '11000000-0000-4000-8000-000000000013'::uuid),
      ('1e68e350-893b-4cf9-8942-a2087cce2757'::uuid, '11000000-0000-4000-8000-000000000016'::uuid, 'lawyer_application_decided'::text, '11000000-0000-4000-8000-000000000016'::uuid),
      ('27905852-5b58-4ccd-ba4c-3f1597dd027b'::uuid, '11000000-0000-4000-8000-000000000001'::uuid, 'case_sharing_withdrawn'::text, 'e2d2897c-9ce5-49cf-b933-d5fdbedec4a8'::uuid),
      ('290fb560-c9f2-418e-81bd-5dea5189ed20'::uuid, '11000000-0000-4000-8000-000000000001'::uuid, 'consultation_decided'::text, '7354f6ae-17a1-40e4-9f25-2cb1b0128fcd'::uuid),
      ('32d655a3-0229-43ef-b26a-b3f7fe82704c'::uuid, '11000000-0000-4000-8000-000000000015'::uuid, 'consultation_received'::text, 'faf81a75-0d22-45d8-850d-180a91694fc2'::uuid),
      ('4683c084-6230-4db4-8d81-18724802366a'::uuid, '11000000-0000-4000-8000-000000000001'::uuid, 'consultation_decided'::text, '83008cbc-454e-47ee-9cf7-91cb1eb1bc65'::uuid),
      ('49b8fa87-01ed-40c5-ba6d-565b3ad8f76a'::uuid, '11000000-0000-4000-8000-000000000014'::uuid, 'consultation_received'::text, '7354f6ae-17a1-40e4-9f25-2cb1b0128fcd'::uuid),
      ('4afbb467-f07a-4234-b974-b9d53d625346'::uuid, '11000000-0000-4000-8000-000000000001'::uuid, 'consultation_decided'::text, 'fd5a6535-c6de-42f2-9ec8-c53780842df9'::uuid),
      ('4b16f0ff-7817-4ed1-a77a-1496ff6a6ed5'::uuid, '11000000-0000-4000-8000-000000000001'::uuid, 'consultation_cancelled'::text, '2f6d02ff-09cf-447a-92f6-9ae2ae385263'::uuid),
      ('4bd0237f-192d-42ed-8e6e-b6bc7f950e36'::uuid, '11000000-0000-4000-8000-000000000001'::uuid, 'case_shared'::text, 'e2d2897c-9ce5-49cf-b933-d5fdbedec4a8'::uuid),
      ('57f9e968-d948-47fa-be60-9c9a5399e91c'::uuid, '11000000-0000-4000-8000-000000000001'::uuid, 'case_sharing_withdrawn'::text, '90be07d2-6f25-4073-84ca-b10715c008c6'::uuid),
      ('58bc5c22-4b37-4c55-bbec-23c71cfaf0ab'::uuid, '11000000-0000-4000-8000-000000000011'::uuid, 'consultation_received'::text, 'a30dd86a-10be-473e-b2e8-42fdb611af8a'::uuid),
      ('65af88a3-c657-458e-ad79-7c11bc9a47d9'::uuid, '11000000-0000-4000-8000-000000000001'::uuid, 'case_shared'::text, '90be07d2-6f25-4073-84ca-b10715c008c6'::uuid),
      ('6fab3f46-2cde-4964-8de8-5bf0e0dd5633'::uuid, '11000000-0000-4000-8000-000000000013'::uuid, 'consultation_received'::text, '83008cbc-454e-47ee-9cf7-91cb1eb1bc65'::uuid),
      ('a1a1f1de-9958-4c2b-b4ae-702015922969'::uuid, '11000000-0000-4000-8000-000000000012'::uuid, 'lawyer_application_decided'::text, '11000000-0000-4000-8000-000000000012'::uuid),
      ('df84447e-8883-43f8-85be-6b1c5911d9a9'::uuid, '11000000-0000-4000-8000-000000000001'::uuid, 'consultation_decided'::text, 'faf81a75-0d22-45d8-850d-180a91694fc2'::uuid),
      ('e3513979-c9e0-4266-ad5f-3920894a9283'::uuid, '11000000-0000-4000-8000-000000000001'::uuid, 'consultation_decided'::text, 'a30dd86a-10be-473e-b2e8-42fdb611af8a'::uuid),
      ('e6fbd81c-03c0-4d3d-86d3-364b47d421af'::uuid, '11000000-0000-4000-8000-000000000012'::uuid, 'consultation_received'::text, '2f6d02ff-09cf-447a-92f6-9ae2ae385263'::uuid),
      ('e7172c00-6038-4ac9-a086-d32c9c8db4d6'::uuid, '11000000-0000-4000-8000-000000000014'::uuid, 'lawyer_application_decided'::text, '11000000-0000-4000-8000-000000000014'::uuid),
      ('eb72967f-a98f-4986-8fac-795f02bb2dfe'::uuid, '11000000-0000-4000-8000-000000000011'::uuid, 'lawyer_application_decided'::text, '11000000-0000-4000-8000-000000000011'::uuid)
    ), actual AS (SELECT id, recipient_id, kind::text, related_id FROM public.notifications)
    (SELECT * FROM actual EXCEPT SELECT * FROM expected)
    UNION ALL (SELECT * FROM expected EXCEPT SELECT * FROM actual)
  ) THEN RAISE EXCEPTION 'Cleanup refused: notification IDs or relationships differ from reviewed inventory'; END IF;
  IF EXISTS (
    WITH expected(id, actor_id, action, target_id) AS (VALUES
      ('4e879f30-607d-4beb-8f4f-8f983d5793cd'::uuid, '11000000-0000-4000-8000-000000000002'::uuid, 'lawyer_suspended'::text, '11000000-0000-4000-8000-000000000011'::uuid),
      ('62dbe315-401b-427b-bd15-972a66f57d39'::uuid, '11000000-0000-4000-8000-000000000002'::uuid, 'lawyer_suspended'::text, '11000000-0000-4000-8000-000000000015'::uuid),
      ('70bf8dc4-0a04-45af-bf21-b4d48b831164'::uuid, '11000000-0000-4000-8000-000000000002'::uuid, 'lawyer_suspended'::text, '11000000-0000-4000-8000-000000000012'::uuid),
      ('84804e26-ed0d-4e6b-ae25-319a8a04be77'::uuid, '11000000-0000-4000-8000-000000000002'::uuid, 'lawyer_application_approve'::text, '11000000-0000-4000-8000-000000000016'::uuid),
      ('88b8219f-8ad8-46fe-8ccf-1c927ee5eeba'::uuid, '11000000-0000-4000-8000-000000000002'::uuid, 'lawyer_application_approve'::text, '11000000-0000-4000-8000-000000000013'::uuid),
      ('8e1c148d-7d49-43c2-a652-8cf6e64c3d11'::uuid, '11000000-0000-4000-8000-000000000002'::uuid, 'lawyer_application_approve'::text, '11000000-0000-4000-8000-000000000015'::uuid),
      ('9aad014e-1787-4f2a-8653-c0ef800f71c0'::uuid, '11000000-0000-4000-8000-000000000002'::uuid, 'lawyer_suspended'::text, '11000000-0000-4000-8000-000000000014'::uuid),
      ('a2783bad-2cb9-48df-bb9b-97915eea2d28'::uuid, '11000000-0000-4000-8000-000000000002'::uuid, 'lawyer_application_approve'::text, '11000000-0000-4000-8000-000000000012'::uuid),
      ('b303a62a-d589-4fc4-aeac-ad893b11e11f'::uuid, '11000000-0000-4000-8000-000000000002'::uuid, 'lawyer_application_approve'::text, '11000000-0000-4000-8000-000000000014'::uuid),
      ('f0a2587a-ccd2-48cf-bc8c-0788cae1b65e'::uuid, '11000000-0000-4000-8000-000000000002'::uuid, 'lawyer_application_approve'::text, '11000000-0000-4000-8000-000000000011'::uuid),
      ('f66bd537-4641-4a6f-b255-1a832340b71b'::uuid, '11000000-0000-4000-8000-000000000002'::uuid, 'lawyer_suspended'::text, '11000000-0000-4000-8000-000000000013'::uuid),
      ('fbf4ce47-e64c-4075-aa23-453d919e505a'::uuid, '11000000-0000-4000-8000-000000000002'::uuid, 'lawyer_suspended'::text, '11000000-0000-4000-8000-000000000016'::uuid)
    ), actual AS (SELECT id, actor_id, action, target_id::uuid FROM app_private.audit_events WHERE target_type = 'lawyer')
    (SELECT * FROM actual EXCEPT SELECT * FROM expected)
    UNION ALL (SELECT * FROM expected EXCEPT SELECT * FROM actual)
  ) THEN RAISE EXCEPTION 'Cleanup refused: audit IDs or relationships differ from reviewed inventory'; END IF;
  IF EXISTS (
    WITH expected(request_id, case_id) AS (VALUES
      ('a30dd86a-10be-473e-b2e8-42fdb611af8a'::uuid, NULL::uuid),
      ('2f6d02ff-09cf-447a-92f6-9ae2ae385263'::uuid, NULL::uuid),
      ('83008cbc-454e-47ee-9cf7-91cb1eb1bc65'::uuid, '794dd686-b939-4d75-a996-840ccdd22a33'::uuid),
      ('7354f6ae-17a1-40e4-9f25-2cb1b0128fcd'::uuid, '21b59b0a-2b70-4a27-93e5-369971911cac'::uuid),
      ('faf81a75-0d22-45d8-850d-180a91694fc2'::uuid, 'e2d2897c-9ce5-49cf-b933-d5fdbedec4a8'::uuid),
      ('fd5a6535-c6de-42f2-9ec8-c53780842df9'::uuid, '90be07d2-6f25-4073-84ca-b10715c008c6'::uuid)
    ), actual AS (SELECT r.id, c.id FROM public.consultation_requests r LEFT JOIN app_private.cases c ON c.accepted_request_id = r.id)
    (SELECT * FROM actual EXCEPT SELECT * FROM expected)
    UNION ALL (SELECT * FROM expected EXCEPT SELECT * FROM actual)
  ) THEN RAISE EXCEPTION 'Cleanup refused: generated request or case identities differ'; END IF;
  IF (SELECT count(*) FROM information_schema.tables WHERE table_schema IN ('public','app_private') AND table_type = 'BASE TABLE') <> 22 THEN
    RAISE EXCEPTION 'Cleanup refused: application table inventory differs';
  END IF;
  IF md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure)) <> 'a721bc9eb13339e3c7e3db8c2fc81a7e' THEN
    RAISE EXCEPTION 'Cleanup refused: consent definition differs';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_extension e JOIN pg_namespace n ON n.oid=e.extnamespace
                 WHERE e.extname='pgtap' AND e.extversion='1.3.3' AND n.nspname='extensions') THEN
    RAISE EXCEPTION 'Cleanup refused: expected pgTAP extension differs';
  END IF;
  -- No unexpected Auth records may be deleted by cascading foreign keys.
  FOR v_table IN SELECT n.nspname, c.relname, c.oid FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
    WHERE n.nspname='auth' AND c.relkind IN ('r','p') AND c.relname NOT IN ('users','schema_migrations')
  LOOP
    IF NOT has_table_privilege(v_table.oid, 'SELECT') THEN RAISE EXCEPTION 'Cleanup refused: cannot inspect auth.%', v_table.relname; END IF;
    EXECUTE format('SELECT count(*) FROM %I.%I', v_table.nspname, v_table.relname) INTO v_rows;
    IF v_rows <> 0 THEN RAISE EXCEPTION 'Cleanup refused: auth.% has unexpected rows', v_table.relname; END IF;
  END LOOP;
END;
$exact_fixture_guard$;

-- Detect any change to the reviewed synthetic application rows, including
-- non-key fields. Normalize timestamp/float output exactly as in baseline.
SET LOCAL TIME ZONE 'UTC';
SET LOCAL DateStyle = 'ISO, MDY';
SET LOCAL extra_float_digits = 3;
DO $fixture_row_guard$
DECLARE v record; actual_count bigint; actual_digest text;
BEGIN
  FOR v IN SELECT * FROM (VALUES
      ('app_private', 'account_roles', 8::bigint, '1b2968a479d118f675c05eb27490c567'),
      ('app_private', 'audit_events', 12::bigint, '002d5b98e8a345d511c6987ce9e562aa'),
      ('app_private', 'case_private', 4::bigint, '1bf26e10c19f6260dbd98e4e8012e908'),
      ('app_private', 'cases', 4::bigint, '3e2bf0f7cfe10f90708501b5197dabd3'),
      ('app_private', 'lawyer_credentials', 6::bigint, 'cc1fe06a66cd063ee491db229c621949'),
      ('app_private', 'user_contacts', 8::bigint, 'e53471b230077b0724872cade0ef18d9'),
      ('public', 'article_versions', 0::bigint, 'd41d8cd98f00b204e9800998ecf8427e'),
      ('public', 'case_shares', 2::bigint, 'a2db3ef433df2cf43ee30b29b00c6d40'),
      ('public', 'case_updates', 0::bigint, 'd41d8cd98f00b204e9800998ecf8427e'),
      ('public', 'consent_acceptances', 8::bigint, '88ad6f33b4686721f18cd94b457c3596'),
      ('public', 'consultation_requests', 6::bigint, '420c33d4943bc9afd67fcd87a6fa3565'),
      ('public', 'helplines', 0::bigint, 'd41d8cd98f00b204e9800998ecf8427e'),
      ('public', 'lawyer_courts', 0::bigint, 'd41d8cd98f00b204e9800998ecf8427e'),
      ('public', 'lawyer_languages', 0::bigint, 'd41d8cd98f00b204e9800998ecf8427e'),
      ('public', 'lawyer_practice_areas', 0::bigint, 'd41d8cd98f00b204e9800998ecf8427e'),
      ('public', 'lawyer_public_profiles', 6::bigint, '0de5a701e23289c0d39c111d0d094d0a'),
      ('public', 'notifications', 22::bigint, '0ef07b48b11ec49ece3797d00cfa748f'),
      ('public', 'practice_areas', 0::bigint, 'd41d8cd98f00b204e9800998ecf8427e'),
      ('public', 'profiles', 8::bigint, '4161937fd95a77a0d2a94d67878005fb'),
      ('public', 'question_history', 0::bigint, 'd41d8cd98f00b204e9800998ecf8427e'),
      ('public', 'reports', 0::bigint, 'd41d8cd98f00b204e9800998ecf8427e'),
      ('public', 'request_articles', 0::bigint, 'd41d8cd98f00b204e9800998ecf8427e')
    ) AS expected(schema_name, table_name, expected_count, expected_digest)
  LOOP
    EXECUTE format($query$SELECT count(*), md5(coalesce(string_agg(to_jsonb(t)::text, E'\n' ORDER BY to_jsonb(t)::text), '')) FROM %I.%I t$query$, v.schema_name, v.table_name)
      INTO actual_count, actual_digest;
    IF actual_count <> v.expected_count OR actual_digest IS DISTINCT FROM v.expected_digest THEN
      RAISE EXCEPTION 'Cleanup refused: reviewed rows changed in %.%', v.schema_name, v.table_name;
    END IF;
  END LOOP;
END;
$fixture_row_guard$;
