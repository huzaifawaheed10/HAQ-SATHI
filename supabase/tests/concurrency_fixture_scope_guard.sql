-- Included by the read-only cleanup preview and separately approved cleanup.
-- Refuses to operate unless every row is attributable to the fixed test roster.
DO $fixture_scope$
DECLARE
  v_users uuid[] := ARRAY[
    '11000000-0000-4000-8000-000000000001', '11000000-0000-4000-8000-000000000002',
    '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
    '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
    '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
  ]::uuid[];
  v_lawyers uuid[] := ARRAY[
    '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
    '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
    '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
  ]::uuid[];
  v_request_keys uuid[] := ARRAY[
    '22000000-0000-4000-8000-000000000001', '22000000-0000-4000-8000-000000000002',
    '22000000-0000-4000-8000-000000000003', '22000000-0000-4000-8000-000000000004',
    '22000000-0000-4000-8000-000000000005', '22000000-0000-4000-8000-000000000006'
  ]::uuid[];
  v_admin_id uuid := '11000000-0000-4000-8000-000000000002';
BEGIN
  IF (SELECT count(*) FROM auth.users) <> 8
     OR (SELECT count(*) FROM auth.users WHERE id = ANY(v_users)) <> 8 THEN
    RAISE EXCEPTION 'Cleanup refused: Auth contains non-fixture or missing users';
  END IF;
  IF EXISTS (
       SELECT 1
       FROM (VALUES
         ('11000000-0000-4000-8000-000000000001'::uuid, 'concurrency-citizen@haqsathi.test'),
         ('11000000-0000-4000-8000-000000000002'::uuid, 'concurrency-admin@haqsathi.test'),
         ('11000000-0000-4000-8000-000000000011'::uuid, 'concurrency-lawyer-01@haqsathi.test'),
         ('11000000-0000-4000-8000-000000000012'::uuid, 'concurrency-lawyer-02@haqsathi.test'),
         ('11000000-0000-4000-8000-000000000013'::uuid, 'concurrency-lawyer-03@haqsathi.test'),
         ('11000000-0000-4000-8000-000000000014'::uuid, 'concurrency-lawyer-04@haqsathi.test'),
         ('11000000-0000-4000-8000-000000000015'::uuid, 'concurrency-lawyer-05@haqsathi.test'),
         ('11000000-0000-4000-8000-000000000016'::uuid, 'concurrency-lawyer-06@haqsathi.test')
       ) AS fixture(user_id, expected_email)
       LEFT JOIN auth.users AS auth_user ON auth_user.id = fixture.user_id
       WHERE auth_user.email IS DISTINCT FROM fixture.expected_email
     ) THEN
    RAISE EXCEPTION 'Cleanup refused: Auth identities no longer match the synthetic manifest';
  END IF;
  IF EXISTS (
       SELECT 1
       FROM (VALUES
         ('11000000-0000-4000-8000-000000000001'::uuid, NULL::text),
         ('11000000-0000-4000-8000-000000000002'::uuid, NULL::text),
         ('11000000-0000-4000-8000-000000000011'::uuid, 'Synthetic Concurrency Lawyer 01'),
         ('11000000-0000-4000-8000-000000000012'::uuid, 'Synthetic Concurrency Lawyer 02'),
         ('11000000-0000-4000-8000-000000000013'::uuid, 'Synthetic Concurrency Lawyer 03'),
         ('11000000-0000-4000-8000-000000000014'::uuid, 'Synthetic Concurrency Lawyer 04'),
         ('11000000-0000-4000-8000-000000000015'::uuid, 'Synthetic Concurrency Lawyer 05'),
         ('11000000-0000-4000-8000-000000000016'::uuid, 'Synthetic Concurrency Lawyer 06')
       ) AS fixture(user_id, expected_display_name)
       LEFT JOIN public.profiles AS profile ON profile.user_id = fixture.user_id
       WHERE profile.display_name IS DISTINCT FROM fixture.expected_display_name
     ) THEN
    RAISE EXCEPTION 'Cleanup refused: profile values no longer match the synthetic manifest';
  END IF;
  IF EXISTS (SELECT 1 FROM public.profiles WHERE user_id <> ALL(v_users))
     OR EXISTS (SELECT 1 FROM public.consent_acceptances WHERE user_id <> ALL(v_users))
     OR EXISTS (SELECT 1 FROM app_private.account_roles WHERE user_id <> ALL(v_users))
     OR EXISTS (SELECT 1 FROM app_private.user_contacts WHERE user_id <> ALL(v_users))
     OR EXISTS (SELECT 1 FROM public.lawyer_public_profiles WHERE user_id <> ALL(v_lawyers))
     OR EXISTS (SELECT 1 FROM app_private.lawyer_credentials
                WHERE lawyer_user_id <> ALL(v_lawyers)
                   OR reviewed_by IS DISTINCT FROM '11000000-0000-4000-8000-000000000002') THEN
    RAISE EXCEPTION 'Cleanup refused: account rows extend outside the explicit fixture IDs';
  END IF;
  IF EXISTS (SELECT 1 FROM public.consultation_requests
             WHERE citizen_id <> '11000000-0000-4000-8000-000000000001'
                OR lawyer_id <> ALL(v_lawyers)
                OR idempotency_key <> ALL(v_request_keys)
                OR description NOT IN (
                  'Synthetic concurrency request 01', 'Synthetic concurrency request 02',
                  'Synthetic concurrency request 03', 'Synthetic concurrency request 04',
                  'Synthetic concurrency request 05', 'Synthetic concurrency request 06')
                OR citizen_shares_phone OR lawyer_shares_phone) THEN
    RAISE EXCEPTION 'Cleanup refused: request rows extend outside the six manifest keys';
  END IF;
  IF EXISTS (
       SELECT 1 FROM app_private.cases AS case_record
       LEFT JOIN public.consultation_requests AS request_record
         ON request_record.id = case_record.accepted_request_id
       WHERE case_record.lawyer_id <> ALL(v_lawyers)
          OR request_record.idempotency_key IS NULL
          OR request_record.idempotency_key <> ALL(v_request_keys)
     ) THEN
    RAISE EXCEPTION 'Cleanup refused: cases are not linked only to manifest requests';
  END IF;
  IF EXISTS (SELECT 1 FROM public.case_shares WHERE lawyer_user_id <> ALL(v_lawyers)
                OR citizen_id <> '11000000-0000-4000-8000-000000000001')
     OR EXISTS (SELECT 1 FROM public.case_updates WHERE lawyer_user_id <> ALL(v_lawyers))
     OR EXISTS (SELECT 1 FROM public.notifications WHERE recipient_id <> ALL(v_users)) THEN
    RAISE EXCEPTION 'Cleanup refused: workflow rows have non-fixture participants';
  END IF;
  IF EXISTS (SELECT 1 FROM app_private.audit_events
             WHERE actor_id IS DISTINCT FROM '11000000-0000-4000-8000-000000000002'
                OR action NOT IN ('lawyer_application_approve', 'lawyer_suspended')
                OR target_type <> 'lawyer'
                OR target_id <> ALL(ARRAY[
                  '11000000-0000-4000-8000-000000000011',
                  '11000000-0000-4000-8000-000000000012',
                  '11000000-0000-4000-8000-000000000013',
                  '11000000-0000-4000-8000-000000000014',
                  '11000000-0000-4000-8000-000000000015',
                  '11000000-0000-4000-8000-000000000016'
                ]::text[])) THEN
    RAISE EXCEPTION 'Cleanup refused: audit rows are not the expected synthetic actions';
  END IF;

  -- The destructive cleanup preview is valid only after all six expected
  -- scenario outcomes have been verified, not after a partial/failed run.
  IF (SELECT count(*) FROM public.profiles) <> 8
     OR (SELECT count(*) FROM public.consent_acceptances
         WHERE user_id = ANY(v_users) AND consent_version = 'privacy-safety-v1') <> 8
     OR (SELECT count(*) FROM app_private.account_roles WHERE user_id = ANY(v_users)) <> 8
     OR (SELECT count(*) FROM app_private.user_contacts WHERE user_id = ANY(v_users)) <> 8
     OR (SELECT count(*) FROM app_private.account_roles
         WHERE user_id = '11000000-0000-4000-8000-000000000001'
           AND role = 'citizen' AND is_active) <> 1
     OR (SELECT count(*) FROM app_private.account_roles
         WHERE user_id = v_admin_id AND role = 'admin' AND is_active) <> 1
     OR (SELECT count(*) FROM app_private.account_roles
         WHERE user_id = ANY(v_lawyers) AND role = 'lawyer' AND is_active) <> 6
     OR (SELECT count(*) FROM app_private.lawyer_credentials
         WHERE lawyer_user_id = ANY(v_lawyers) AND status = 'suspended'
           AND reviewed_by = v_admin_id) <> 6
     OR (SELECT count(*) FROM public.lawyer_public_profiles
         WHERE user_id = ANY(v_lawyers) AND NOT is_listed) <> 6 THEN
    RAISE EXCEPTION 'Cleanup refused: the expected account/suspension outcomes are incomplete';
  END IF;
  IF EXISTS (SELECT 1 FROM app_private.user_contacts
             WHERE phone IS NOT NULL OR emergency_phone IS NOT NULL)
     OR EXISTS (SELECT 1 FROM public.lawyer_public_profiles
                WHERE display_name IS NULL
                   OR display_name NOT LIKE 'Synthetic Concurrency Lawyer %'
                   OR city IS DISTINCT FROM 'Synthetic Test City'
                   OR office_latitude IS NOT NULL OR office_longitude IS NOT NULL
                   OR office_address IS NOT NULL OR office_hours IS NOT NULL
                   OR bio IS NOT NULL OR education IS NOT NULL
                   OR case_highlights IS NOT NULL OR office_pin_shared_at IS NOT NULL)
     OR EXISTS (SELECT 1 FROM app_private.lawyer_credentials
                WHERE submitted_license NOT LIKE 'SYNTHETIC-LICENSE-%'
                   OR verified_license NOT LIKE 'SYNTHETIC-LICENSE-%'
                   OR bar_council <> 'SYNTHETIC TEST BAR')
     OR EXISTS (SELECT 1 FROM app_private.case_private
                WHERE client_name NOT IN (
                  'Synthetic Client 03 Updated', 'Synthetic Client 04',
                  'Synthetic Client 05', 'Synthetic Client 06')
                   OR notes NOT IN (
                     'Synthetic private note for concurrency test.',
                     'Synthetic note committed before suspension.')
                   OR fee_amount_paisa <> 90000
                   OR payment_status <> 'unpaid')
     OR EXISTS (SELECT 1 FROM app_private.cases AS case_record
                WHERE title NOT IN (
                  'SYNTHETIC EDITED BEFORE SUSPENSION',
                  'SYNTHETIC SUSPEND-FIRST CASE',
                  'SYNTHETIC WITHDRAW-FIRST CASE',
                  'SYNTHETIC SUSPEND-WITHDRAW CASE')
                   OR court NOT IN ('Synthetic Court', 'Synthetic Court Updated')
                   OR NOT (
                     case_record.case_type = 'Synthetic Case Type'
                     OR (
                       case_record.case_type = 'Synthetic Type Updated'
                       AND case_record.lawyer_id = '11000000-0000-4000-8000-000000000013'
                       AND case_record.selected_citizen_id = '11000000-0000-4000-8000-000000000001'
                       AND EXISTS (
                         SELECT 1 FROM public.consultation_requests AS request_record
                         WHERE request_record.id = case_record.accepted_request_id
                           AND request_record.lawyer_id = case_record.lawyer_id
                           AND request_record.citizen_id = case_record.selected_citizen_id
                           AND request_record.idempotency_key = '22000000-0000-4000-8000-000000000003'
                       )
                     )
                   )) THEN
    RAISE EXCEPTION 'Cleanup refused: a fixture contains non-synthetic contact, credential, or case values';
  END IF;
  IF (SELECT count(*) FROM public.consultation_requests
       WHERE citizen_id = '11000000-0000-4000-8000-000000000001'
         AND idempotency_key = ANY(v_request_keys)) <> 6
     OR (SELECT count(*) FROM public.consultation_requests
         WHERE status = 'accepted') <> 5
     OR (SELECT count(*) FROM public.consultation_requests
         WHERE status = 'cancelled') <> 1
     OR (SELECT count(*) FROM app_private.cases) <> 4
     OR (SELECT count(*) FROM app_private.case_private) <> 4
     OR (SELECT count(*) FROM public.case_shares WHERE withdrawn_at IS NOT NULL) <> 2
     OR (SELECT count(*) FROM public.case_updates) <> 0 THEN
    RAISE EXCEPTION 'Cleanup refused: final request, case, or sharing outcomes differ';
  END IF;
  IF (SELECT count(*) FROM app_private.audit_events) <> 12
     OR (SELECT count(*) FROM app_private.audit_events
         WHERE actor_id = v_admin_id AND action = 'lawyer_application_approve') <> 6
     OR (SELECT count(*) FROM app_private.audit_events
         WHERE actor_id = v_admin_id AND action = 'lawyer_suspended') <> 6 THEN
    RAISE EXCEPTION 'Cleanup refused: expected six approvals and six suspensions in the audit trail';
  END IF;
  IF (SELECT count(*) FROM public.notifications) <> 22
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'lawyer_application_decided') <> 6
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_received') <> 6
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_decided') <> 5
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_cancelled') <> 1
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'case_shared') <> 2
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'case_sharing_withdrawn') <> 2 THEN
    RAISE EXCEPTION 'Cleanup refused: notification counts differ from expected scenario side effects';
  END IF;

  IF NOT EXISTS (
       SELECT 1 FROM app_private.cases AS case_record
       JOIN public.consultation_requests AS request_record
         ON request_record.id = case_record.accepted_request_id
       JOIN app_private.case_private AS private_record
         ON private_record.case_id = case_record.id
       WHERE request_record.idempotency_key = '22000000-0000-4000-8000-000000000003'
         AND case_record.lawyer_id = '11000000-0000-4000-8000-000000000013'
         AND case_record.title = 'SYNTHETIC EDITED BEFORE SUSPENSION'
         AND case_record.case_type = 'Synthetic Type Updated'
         AND private_record.client_name = 'Synthetic Client 03 Updated'
         AND private_record.notes = 'Synthetic note committed before suspension.'
     ) OR NOT EXISTS (
       SELECT 1 FROM app_private.cases AS case_record
       JOIN public.consultation_requests AS request_record
         ON request_record.id = case_record.accepted_request_id
       JOIN app_private.case_private AS private_record
         ON private_record.case_id = case_record.id
       WHERE request_record.idempotency_key = '22000000-0000-4000-8000-000000000004'
         AND case_record.lawyer_id = '11000000-0000-4000-8000-000000000014'
         AND case_record.title = 'SYNTHETIC SUSPEND-FIRST CASE'
         AND case_record.case_type = 'Synthetic Case Type'
         AND private_record.client_name = 'Synthetic Client 04'
         AND private_record.notes = 'Synthetic private note for concurrency test.'
     ) THEN
    RAISE EXCEPTION 'Cleanup refused: case-edit orderings did not leave their expected values';
  END IF;
  IF (SELECT count(*) FROM public.case_shares AS share_record
      JOIN app_private.cases AS case_record ON case_record.id = share_record.case_id
      JOIN public.consultation_requests AS request_record
        ON request_record.id = case_record.accepted_request_id
      WHERE (request_record.idempotency_key = '22000000-0000-4000-8000-000000000005'
             AND share_record.title = 'SYNTHETIC WITHDRAW-FIRST CASE')
         OR (request_record.idempotency_key = '22000000-0000-4000-8000-000000000006'
             AND share_record.title = 'SYNTHETIC SUSPEND-WITHDRAW CASE')) <> 2 THEN
    RAISE EXCEPTION 'Cleanup refused: withdrawn client snapshots are incomplete';
  END IF;

  -- Setup and six scenarios do not populate these unrelated catalogs/workflows.
  IF (SELECT count(*) FROM public.practice_areas) <> 0
     OR (SELECT count(*) FROM public.lawyer_practice_areas) <> 0
     OR (SELECT count(*) FROM public.lawyer_languages) <> 0
     OR (SELECT count(*) FROM public.lawyer_courts) <> 0
     OR (SELECT count(*) FROM public.request_articles) <> 0
     OR (SELECT count(*) FROM public.question_history) <> 0
     OR (SELECT count(*) FROM public.article_versions) <> 0
     OR (SELECT count(*) FROM public.helplines) <> 0
     OR (SELECT count(*) FROM public.reports) <> 0 THEN
    RAISE EXCEPTION 'Cleanup refused: unrelated lookup, legal, report, or history rows exist';
  END IF;
END;
$fixture_scope$;
