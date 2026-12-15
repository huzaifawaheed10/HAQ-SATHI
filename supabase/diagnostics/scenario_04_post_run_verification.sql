-- Count/state-only verification after approved synthetic Scenario 04.
\set ON_ERROR_STOP on
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
DO $check$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_private.cases c
    JOIN app_private.case_private p ON p.case_id = c.id
    JOIN public.consultation_requests r ON r.id = c.accepted_request_id
      AND r.lawyer_id = c.lawyer_id AND r.citizen_id = c.selected_citizen_id
    JOIN app_private.lawyer_credentials lc ON lc.lawyer_user_id = c.lawyer_id
    JOIN app_private.account_roles lr ON lr.user_id = c.lawyer_id
    JOIN public.lawyer_public_profiles lp ON lp.user_id = c.lawyer_id
    WHERE c.id = '21b59b0a-2b70-4a27-93e5-369971911cac'
      AND r.id = '7354f6ae-17a1-40e4-9f25-2cb1b0128fcd'
      AND r.idempotency_key = '22000000-0000-4000-8000-000000000004'
      AND c.lawyer_id = '11000000-0000-4000-8000-000000000014'
      AND c.selected_citizen_id = '11000000-0000-4000-8000-000000000001'
      AND r.status = 'accepted' AND c.stage = 'filed'
      AND c.title = 'SYNTHETIC SUSPEND-FIRST CASE'
      AND c.court = 'Synthetic Court' AND c.case_type = 'Synthetic Case Type'
      AND c.hearing_at = c.created_at + interval '14 days' AND c.updated_at = c.created_at
      AND p.client_name = 'Synthetic Client 04'
      AND p.notes = 'Synthetic private note for concurrency test.'
      AND p.reminder_minutes = 30 AND p.fee_amount_paisa = 90000 AND p.payment_status = 'unpaid'
      AND lc.status = 'suspended' AND lr.role = 'lawyer' AND lr.is_active AND NOT lp.is_listed
  ) THEN
    RAISE EXCEPTION 'Scenario 04 case was changed or its relationship/lawyer state differs';
  END IF;
  IF EXISTS (SELECT 1 FROM public.case_shares WHERE case_id = '21b59b0a-2b70-4a27-93e5-369971911cac')
     OR EXISTS (SELECT 1 FROM public.case_updates WHERE case_id = '21b59b0a-2b70-4a27-93e5-369971911cac')
     OR EXISTS (SELECT 1 FROM public.notifications WHERE related_id = '21b59b0a-2b70-4a27-93e5-369971911cac')
     OR (SELECT count(*) FROM public.notifications
         WHERE related_id = '7354f6ae-17a1-40e4-9f25-2cb1b0128fcd'
           AND recipient_id = '11000000-0000-4000-8000-000000000014' AND kind = 'consultation_received') <> 1
     OR (SELECT count(*) FROM public.notifications
         WHERE related_id = '7354f6ae-17a1-40e4-9f25-2cb1b0128fcd'
           AND recipient_id = '11000000-0000-4000-8000-000000000001' AND kind = 'consultation_decided') <> 1
     OR EXISTS (SELECT 1 FROM public.notifications WHERE related_id = '7354f6ae-17a1-40e4-9f25-2cb1b0128fcd'
                AND kind = 'consultation_cancelled')
     OR (SELECT count(*) FROM app_private.audit_events
         WHERE actor_id = '11000000-0000-4000-8000-000000000002'
           AND action = 'lawyer_suspended' AND target_type = 'lawyer'
           AND target_id = '11000000-0000-4000-8000-000000000014') <> 1 THEN
    RAISE EXCEPTION 'Scenario 04 sharing, notification or audit state differs';
  END IF;
  IF (SELECT count(*) FROM auth.users) <> 8
     OR (SELECT count(*) FROM public.consent_acceptances) <> 8
     OR (SELECT count(*) FROM public.consultation_requests WHERE status = 'accepted') <> 5
     OR (SELECT count(*) FROM public.consultation_requests WHERE status = 'cancelled') <> 1
     OR (SELECT count(*) FROM public.consultation_requests) <> 6
     OR (SELECT count(*) FROM app_private.lawyer_credentials WHERE status = 'verified') <> 2
     OR (SELECT count(*) FROM app_private.lawyer_credentials WHERE status = 'suspended') <> 4
     OR (SELECT count(*) FROM app_private.cases) <> 4
     OR (SELECT count(*) FROM app_private.case_private) <> 4
     OR (SELECT count(*) FROM public.case_shares WHERE withdrawn_at IS NULL) <> 2
     OR (SELECT count(*) FROM public.case_shares) <> 2
     OR (SELECT count(*) FROM public.notifications) <> 20
     OR (SELECT count(*) FROM app_private.audit_events) <> 10
     OR (SELECT count(*) FROM public.reports) <> 0
     OR (SELECT count(*) FROM public.case_updates) <> 0 THEN
    RAISE EXCEPTION 'Scenario 04 overall fixture counts differ';
  END IF;
  IF (SELECT count(*) FROM public.notifications WHERE kind = 'lawyer_application_decided') <> 6
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_received') <> 6
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_decided') <> 5
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_cancelled') <> 1
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'case_shared') <> 2
     OR (SELECT count(*) FROM app_private.audit_events WHERE action = 'lawyer_application_approve') <> 6
     OR (SELECT count(*) FROM app_private.audit_events WHERE action = 'lawyer_suspended') <> 4 THEN
    RAISE EXCEPTION 'Scenario 04 total notification or audit kinds differ';
  END IF;
  IF has_table_privilege('authenticated', 'app_private.cases', 'SELECT')
     OR has_table_privilege('authenticated', 'app_private.case_private', 'SELECT') THEN
    RAISE EXCEPTION 'Authenticated clients have unexpected direct private-case access';
  END IF;
  IF md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure))
       <> 'a721bc9eb13339e3c7e3db8c2fc81a7e' THEN
    RAISE EXCEPTION 'Consent-function fingerprint changed';
  END IF;
END;
$check$;

SELECT c.stage, c.case_type, r.status AS request_status,
       lc.status AS lawyer_status, lr.is_active AS lawyer_active, lp.is_listed,
       EXISTS (SELECT 1 FROM public.case_shares s WHERE s.case_id = c.id) AS case_shared
FROM app_private.cases c
JOIN public.consultation_requests r ON r.id = c.accepted_request_id
JOIN app_private.lawyer_credentials lc ON lc.lawyer_user_id = c.lawyer_id
JOIN app_private.account_roles lr ON lr.user_id = c.lawyer_id
JOIN public.lawyer_public_profiles lp ON lp.user_id = c.lawyer_id
WHERE c.id = '21b59b0a-2b70-4a27-93e5-369971911cac';
SELECT kind::text AS notice_kind, count(*) AS notice_count FROM public.notifications
WHERE related_id = '7354f6ae-17a1-40e4-9f25-2cb1b0128fcd' GROUP BY kind ORDER BY kind;
SELECT action, count(*) AS event_count FROM app_private.audit_events
WHERE actor_id = '11000000-0000-4000-8000-000000000002' AND target_type = 'lawyer'
  AND target_id = '11000000-0000-4000-8000-000000000014' GROUP BY action ORDER BY action;
SELECT (SELECT count(*) FROM auth.users) AS auth_users,
       (SELECT count(*) FROM public.consultation_requests WHERE status = 'cancelled') AS cancelled_requests,
       (SELECT count(*) FROM public.consultation_requests WHERE status = 'accepted') AS accepted_requests,
       (SELECT count(*) FROM app_private.cases) AS private_cases,
       (SELECT count(*) FROM public.case_shares) AS client_shares,
       (SELECT count(*) FROM public.notifications) AS notifications,
       (SELECT count(*) FROM app_private.audit_events) AS audit_events;
SELECT md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure)) AS consent_function_fingerprint;

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000001', true);
DO $citizen_privacy$
BEGIN
  IF EXISTS (SELECT 1 FROM public.case_shares WHERE case_id = '21b59b0a-2b70-4a27-93e5-369971911cac')
     OR EXISTS (SELECT 1 FROM public.case_updates WHERE case_id = '21b59b0a-2b70-4a27-93e5-369971911cac') THEN
    RAISE EXCEPTION 'Citizen can see an unshared Scenario 04 case or update';
  END IF;
END;
$citizen_privacy$;
RESET ROLE;
ROLLBACK;

-- Also independently check the suspended lawyer's private-case access.
\set scenario_slot 04
\ir ../tests/concurrency_scenario_verify.sql
