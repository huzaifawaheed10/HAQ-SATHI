-- Read-only check of the committed initial synthetic fixtures; no personal data
-- or credential fields are selected.
\set ON_ERROR_STOP on
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;

DO $fixture_check$
DECLARE
  v_fixture_users uuid[] := ARRAY[
    '11000000-0000-4000-8000-000000000001', '11000000-0000-4000-8000-000000000002',
    '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
    '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
    '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
  ]::uuid[];
BEGIN
  IF (SELECT count(*) FROM auth.users) <> 8
     OR (SELECT count(*) FROM auth.users WHERE id = ANY(v_fixture_users)) <> 8
     OR (SELECT count(*) FROM public.consent_acceptances) <> 8
     OR (SELECT count(*) FROM public.consent_acceptances
         WHERE user_id = ANY(v_fixture_users)
           AND consent_version = 'privacy-safety-v1') <> 8 THEN
    RAISE EXCEPTION 'Auth or current-consent fixture verification failed';
  END IF;
  IF (SELECT count(*) FROM app_private.account_roles WHERE role = 'admin'
      AND is_active AND user_id = '11000000-0000-4000-8000-000000000002') <> 1
     OR (SELECT count(*) FROM app_private.account_roles WHERE role = 'citizen'
         AND is_active AND user_id = '11000000-0000-4000-8000-000000000001') <> 1
     OR (SELECT count(*) FROM app_private.account_roles WHERE role = 'lawyer'
         AND is_active AND user_id = ANY(v_fixture_users[3:8])) <> 6
     OR (SELECT count(*) FROM app_private.lawyer_credentials
         WHERE status = 'verified' AND lawyer_user_id = ANY(v_fixture_users[3:8])
           AND reviewed_by = '11000000-0000-4000-8000-000000000002'
           AND verified_license = submitted_license) <> 6
     OR (SELECT count(*) FROM public.lawyer_public_profiles
         WHERE is_listed AND available
           AND user_id = ANY(v_fixture_users[3:8])) <> 6 THEN
    RAISE EXCEPTION 'Synthetic admin or verified/available lawyer fixture is invalid';
  END IF;
  IF (SELECT count(*) FROM public.consultation_requests) <> 6
     OR (SELECT count(*) FROM public.consultation_requests WHERE status = 'sent') <> 2
     OR (SELECT count(*) FROM public.consultation_requests WHERE status = 'accepted') <> 4
     OR (SELECT count(*) FROM app_private.cases) <> 4
     OR (SELECT count(*) FROM app_private.case_private) <> 4
     OR (SELECT count(*) FROM public.case_shares WHERE withdrawn_at IS NULL) <> 2
     OR (SELECT count(*) FROM public.case_shares) <> 2
     OR (SELECT count(*) FROM public.notifications) <> 18
     OR (SELECT count(*) FROM app_private.audit_events) <> 6 THEN
    RAISE EXCEPTION 'Request/case/share fixture counts differ from the manifest';
  END IF;
  IF (SELECT count(*) FROM public.profiles) <> 8
     OR (SELECT count(*) FROM app_private.account_roles) <> 8
     OR (SELECT count(*) FROM app_private.user_contacts) <> 8
     OR (SELECT count(*) FROM app_private.lawyer_credentials) <> 6
     OR (SELECT count(*) FROM public.lawyer_public_profiles) <> 6
     OR (SELECT count(*) FROM public.case_updates) <> 0
     OR (SELECT count(*) FROM public.reports) <> 0
     OR (SELECT count(*) FROM public.request_articles) <> 0
     OR (SELECT count(*) FROM public.practice_areas) <> 0
     OR (SELECT count(*) FROM public.lawyer_practice_areas) <> 0
     OR (SELECT count(*) FROM public.lawyer_languages) <> 0
     OR (SELECT count(*) FROM public.lawyer_courts) <> 0
     OR (SELECT count(*) FROM public.question_history) <> 0
     OR (SELECT count(*) FROM public.article_versions) <> 0
     OR (SELECT count(*) FROM public.helplines) <> 0 THEN
    RAISE EXCEPTION 'Unexpected fixture or unrelated workflow rows';
  END IF;
  IF (SELECT count(*) FROM app_private.cases AS case_record
      JOIN public.consultation_requests AS request_record
        ON request_record.id = case_record.accepted_request_id
       AND request_record.lawyer_id = case_record.lawyer_id
       AND request_record.citizen_id = case_record.selected_citizen_id
      JOIN app_private.case_private AS private_record ON private_record.case_id = case_record.id
      WHERE request_record.status = 'accepted'
        AND case_record.selected_citizen_id = '11000000-0000-4000-8000-000000000001'
        AND case_record.stage = 'filed'
        AND private_record.payment_status = 'unpaid'
        AND private_record.fee_amount_paisa = 90000) <> 4
     OR EXISTS (SELECT 1 FROM app_private.user_contacts
                WHERE phone IS NOT NULL OR emergency_phone IS NOT NULL) THEN
    RAISE EXCEPTION 'Initial case relationships, workflow state or contact privacy differ';
  END IF;
  IF (SELECT count(*) FROM app_private.audit_events
      WHERE actor_id = '11000000-0000-4000-8000-000000000002'
        AND action = 'lawyer_application_approve' AND target_type = 'lawyer'
        AND target_id = ANY(ARRAY[
          '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
          '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
          '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
        ]::text[])) <> 6
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'lawyer_application_decided') <> 6
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_received') <> 6
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_decided') <> 4
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'case_shared') <> 2 THEN
    RAISE EXCEPTION 'Unexpected initial notification or audit events';
  END IF;
  IF EXISTS (
    SELECT 1
    FROM (VALUES
      ('01_accept_first', '11000000-0000-4000-8000-000000000011'::uuid, '22000000-0000-4000-8000-000000000001'::uuid, 'sent', false, false),
      ('02_suspend_first', '11000000-0000-4000-8000-000000000012'::uuid, '22000000-0000-4000-8000-000000000002'::uuid, 'sent', false, false),
      ('03_edit_first', '11000000-0000-4000-8000-000000000013'::uuid, '22000000-0000-4000-8000-000000000003'::uuid, 'accepted', true, false),
      ('04_suspend_edit_first', '11000000-0000-4000-8000-000000000014'::uuid, '22000000-0000-4000-8000-000000000004'::uuid, 'accepted', true, false),
      ('05_withdraw_first', '11000000-0000-4000-8000-000000000015'::uuid, '22000000-0000-4000-8000-000000000005'::uuid, 'accepted', true, true),
      ('06_suspend_withdraw_first', '11000000-0000-4000-8000-000000000016'::uuid, '22000000-0000-4000-8000-000000000006'::uuid, 'accepted', true, true)
    ) AS fixture(slot, lawyer_id, idempotency_key, expected_status, has_case, expects_share)
    LEFT JOIN public.consultation_requests AS request_record
      ON request_record.citizen_id = '11000000-0000-4000-8000-000000000001'
     AND request_record.lawyer_id = fixture.lawyer_id
     AND request_record.idempotency_key = fixture.idempotency_key
    LEFT JOIN app_private.cases AS case_record
      ON case_record.accepted_request_id = request_record.id
     AND case_record.lawyer_id = fixture.lawyer_id
    LEFT JOIN public.case_shares AS share_record
      ON share_record.case_id = case_record.id
    WHERE request_record.id IS NULL
       OR request_record.status::text <> fixture.expected_status
       OR (case_record.id IS NOT NULL) IS DISTINCT FROM fixture.has_case
       OR (share_record.case_id IS NOT NULL) IS DISTINCT FROM fixture.expects_share
  ) THEN
    RAISE EXCEPTION 'A request, case, or sharing choice does not match its scenario slot';
  END IF;
END;
$fixture_check$;

SELECT table_name, row_count
FROM (VALUES
  ('auth.users', (SELECT count(*)::bigint FROM auth.users)),
  ('public.profiles', (SELECT count(*)::bigint FROM public.profiles)),
  ('public.consent_acceptances', (SELECT count(*)::bigint FROM public.consent_acceptances)),
  ('app_private.account_roles', (SELECT count(*)::bigint FROM app_private.account_roles)),
  ('app_private.user_contacts', (SELECT count(*)::bigint FROM app_private.user_contacts)),
  ('public.lawyer_public_profiles', (SELECT count(*)::bigint FROM public.lawyer_public_profiles)),
  ('app_private.lawyer_credentials', (SELECT count(*)::bigint FROM app_private.lawyer_credentials)),
  ('public.consultation_requests', (SELECT count(*)::bigint FROM public.consultation_requests)),
  ('app_private.cases', (SELECT count(*)::bigint FROM app_private.cases)),
  ('app_private.case_private', (SELECT count(*)::bigint FROM app_private.case_private)),
  ('public.case_shares', (SELECT count(*)::bigint FROM public.case_shares)),
  ('public.notifications', (SELECT count(*)::bigint FROM public.notifications)),
  ('app_private.audit_events', (SELECT count(*)::bigint FROM app_private.audit_events))
) AS counts(table_name, row_count)
ORDER BY table_name;

SELECT fixture.slot, request_record.id AS request_id, request_record.status,
       case_record.id AS case_id,
       fixture.has_case AS case_expected,
       (case_record.id IS NOT NULL) IS NOT DISTINCT FROM fixture.has_case AS case_matches,
       fixture.expects_share,
       (share_record.case_id IS NOT NULL) IS NOT DISTINCT FROM fixture.expects_share AS share_matches
FROM (VALUES
  ('01_accept_first', '11000000-0000-4000-8000-000000000011'::uuid, '22000000-0000-4000-8000-000000000001'::uuid, 'sent', false, false),
  ('02_suspend_first', '11000000-0000-4000-8000-000000000012'::uuid, '22000000-0000-4000-8000-000000000002'::uuid, 'sent', false, false),
  ('03_edit_first', '11000000-0000-4000-8000-000000000013'::uuid, '22000000-0000-4000-8000-000000000003'::uuid, 'accepted', true, false),
  ('04_suspend_edit_first', '11000000-0000-4000-8000-000000000014'::uuid, '22000000-0000-4000-8000-000000000004'::uuid, 'accepted', true, false),
  ('05_withdraw_first', '11000000-0000-4000-8000-000000000015'::uuid, '22000000-0000-4000-8000-000000000005'::uuid, 'accepted', true, true),
  ('06_suspend_withdraw_first', '11000000-0000-4000-8000-000000000016'::uuid, '22000000-0000-4000-8000-000000000006'::uuid, 'accepted', true, true)
) AS fixture(slot, lawyer_id, idempotency_key, expected_status, has_case, expects_share)
JOIN public.consultation_requests AS request_record
  ON request_record.citizen_id = '11000000-0000-4000-8000-000000000001'
 AND request_record.lawyer_id = fixture.lawyer_id
 AND request_record.idempotency_key = fixture.idempotency_key
LEFT JOIN app_private.cases AS case_record
  ON case_record.accepted_request_id = request_record.id
 AND case_record.lawyer_id = fixture.lawyer_id
LEFT JOIN public.case_shares AS share_record
  ON share_record.case_id = case_record.id
ORDER BY fixture.slot;

ROLLBACK;
