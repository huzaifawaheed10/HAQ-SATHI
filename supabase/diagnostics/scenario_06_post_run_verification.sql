-- Count/state-only verification after approved synthetic Scenario 06.
\set ON_ERROR_STOP on
\if :{?snapshot_hash}
\else
  DO $missing_hash$ BEGIN RAISE EXCEPTION 'Pre-run snapshot_hash is required'; END; $missing_hash$;
\endif
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SELECT set_config('haqsathi_test.scenario06_snapshot_hash', :'snapshot_hash', true);
DO $check$
DECLARE
  v_snapshot text;
BEGIN
  IF current_setting('haqsathi_test.scenario06_snapshot_hash') !~ '^[0-9a-f]{32}$' THEN
    RAISE EXCEPTION 'Invalid pre-run snapshot hash';
  END IF;
  SELECT md5(jsonb_build_object(
    'case_id', s.case_id, 'lawyer_id', s.lawyer_user_id, 'citizen_id', s.citizen_id,
    'title', s.title, 'court', s.court, 'stage', s.stage::text,
    'hearing_epoch', extract(epoch FROM s.hearing_at), 'progress', s.progress_percent,
    'shared_epoch', extract(epoch FROM s.shared_at))::text)
  INTO v_snapshot FROM public.case_shares s WHERE s.case_id = '90be07d2-6f25-4073-84ca-b10715c008c6';
  IF v_snapshot IS DISTINCT FROM current_setting('haqsathi_test.scenario06_snapshot_hash') THEN
    RAISE EXCEPTION 'Client shared snapshot differs from its pre-withdrawal state';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM app_private.cases c
    JOIN app_private.case_private p ON p.case_id = c.id
    JOIN public.consultation_requests r ON r.id = c.accepted_request_id
      AND r.lawyer_id = c.lawyer_id AND r.citizen_id = c.selected_citizen_id
    JOIN public.case_shares s ON s.case_id = c.id AND s.lawyer_user_id = c.lawyer_id
      AND s.citizen_id = c.selected_citizen_id
    JOIN app_private.lawyer_credentials lc ON lc.lawyer_user_id = c.lawyer_id
    JOIN app_private.account_roles lr ON lr.user_id = c.lawyer_id
    JOIN public.lawyer_public_profiles lp ON lp.user_id = c.lawyer_id
    WHERE c.id = '90be07d2-6f25-4073-84ca-b10715c008c6'
      AND r.id = 'fd5a6535-c6de-42f2-9ec8-c53780842df9'
      AND r.idempotency_key = '22000000-0000-4000-8000-000000000006'
      AND c.lawyer_id = '11000000-0000-4000-8000-000000000016'
      AND c.selected_citizen_id = '11000000-0000-4000-8000-000000000001'
      AND r.status = 'accepted' AND c.stage = 'filed' AND s.withdrawn_at IS NOT NULL
      AND s.withdrawn_at >= s.shared_at AND s.withdrawn_at <= statement_timestamp()
      AND c.title = 'SYNTHETIC SUSPEND-WITHDRAW CASE'
      AND c.court = 'Synthetic Court' AND c.case_type = 'Synthetic Case Type'
      AND c.hearing_at = c.created_at + interval '14 days'
      AND p.client_name = 'Synthetic Client 06' AND p.notes = 'Synthetic private note for concurrency test.'
      AND p.reminder_minutes = 30 AND p.fee_amount_paisa = 90000 AND p.payment_status = 'unpaid'
      AND lc.status = 'suspended' AND lr.role = 'lawyer' AND lr.is_active AND NOT lp.is_listed
  ) THEN
    RAISE EXCEPTION 'Scenario 06 withdrawn case, relationship or lawyer state differs';
  END IF;
  IF (SELECT count(*) FROM public.case_shares WHERE case_id = '90be07d2-6f25-4073-84ca-b10715c008c6' AND withdrawn_at IS NOT NULL) <> 1
     OR EXISTS (SELECT 1 FROM public.case_updates WHERE case_id = '90be07d2-6f25-4073-84ca-b10715c008c6')
     OR (SELECT count(*) FROM public.notifications WHERE related_id = '90be07d2-6f25-4073-84ca-b10715c008c6'
         AND recipient_id = '11000000-0000-4000-8000-000000000001' AND kind = 'case_shared') <> 1
     OR (SELECT count(*) FROM public.notifications WHERE related_id = '90be07d2-6f25-4073-84ca-b10715c008c6'
         AND recipient_id = '11000000-0000-4000-8000-000000000001' AND kind = 'case_sharing_withdrawn') <> 1
     OR (SELECT count(*) FROM public.notifications WHERE related_id = '90be07d2-6f25-4073-84ca-b10715c008c6') <> 2
     OR (SELECT count(*) FROM app_private.audit_events WHERE actor_id = '11000000-0000-4000-8000-000000000002'
         AND action = 'lawyer_suspended' AND target_type = 'lawyer'
         AND target_id = '11000000-0000-4000-8000-000000000016') <> 1 THEN
    RAISE EXCEPTION 'Scenario 06 withdrawal, notification, update or audit state differs';
  END IF;
  IF (SELECT count(*) FROM auth.users) <> 8
     OR (SELECT count(*) FROM public.consent_acceptances) <> 8
     OR (SELECT count(*) FROM public.consultation_requests WHERE status = 'accepted') <> 5
     OR (SELECT count(*) FROM public.consultation_requests WHERE status = 'cancelled') <> 1
     OR (SELECT count(*) FROM public.consultation_requests) <> 6
     OR (SELECT count(*) FROM app_private.lawyer_credentials WHERE status = 'verified') <> 0
     OR (SELECT count(*) FROM app_private.lawyer_credentials WHERE status = 'suspended') <> 6
     OR (SELECT count(*) FROM app_private.cases) <> 4
     OR (SELECT count(*) FROM app_private.case_private) <> 4
     OR (SELECT count(*) FROM public.case_shares WHERE withdrawn_at IS NULL) <> 0
     OR (SELECT count(*) FROM public.case_shares WHERE withdrawn_at IS NOT NULL) <> 2
     OR (SELECT count(*) FROM public.case_shares) <> 2
     OR (SELECT count(*) FROM public.notifications) <> 22
     OR (SELECT count(*) FROM app_private.audit_events) <> 12
     OR (SELECT count(*) FROM public.reports) <> 0
     OR (SELECT count(*) FROM public.case_updates) <> 0 THEN
    RAISE EXCEPTION 'Scenario 06 overall fixture counts differ';
  END IF;
  IF (SELECT count(*) FROM public.notifications WHERE kind = 'lawyer_application_decided') <> 6
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_received') <> 6
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_decided') <> 5
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_cancelled') <> 1
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'case_shared') <> 2
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'case_sharing_withdrawn') <> 2
     OR (SELECT count(*) FROM app_private.audit_events WHERE action = 'lawyer_application_approve') <> 6
     OR (SELECT count(*) FROM app_private.audit_events WHERE action = 'lawyer_suspended') <> 6 THEN
    RAISE EXCEPTION 'Scenario 06 total notification or audit kinds differ';
  END IF;
  IF has_table_privilege('authenticated', 'app_private.cases', 'SELECT')
     OR has_table_privilege('authenticated', 'app_private.case_private', 'SELECT')
     OR EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public'
                AND table_name = 'case_shares' AND column_name IN ('client_name', 'notes', 'fee_amount_paisa', 'reminder_minutes')) THEN
    RAISE EXCEPTION 'Unexpected direct private-case access or private projection fields';
  END IF;
  IF md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure))
       <> 'a721bc9eb13339e3c7e3db8c2fc81a7e' THEN
    RAISE EXCEPTION 'Consent-function fingerprint changed';
  END IF;
END;
$check$;

SELECT s.stage, s.progress_percent, (s.withdrawn_at IS NOT NULL) AS sharing_withdrawn, s.withdrawn_at,
       r.status AS request_status, lc.status AS lawyer_status,
       lr.is_active AS lawyer_active, lp.is_listed,
       'SCENARIO06_SNAPSHOT_HASH=' || md5(jsonb_build_object(
         'case_id', s.case_id, 'lawyer_id', s.lawyer_user_id, 'citizen_id', s.citizen_id,
         'title', s.title, 'court', s.court, 'stage', s.stage::text,
         'hearing_epoch', extract(epoch FROM s.hearing_at), 'progress', s.progress_percent,
         'shared_epoch', extract(epoch FROM s.shared_at))::text) AS shared_snapshot
FROM public.case_shares s
JOIN app_private.cases c ON c.id = s.case_id
JOIN public.consultation_requests r ON r.id = c.accepted_request_id
JOIN app_private.lawyer_credentials lc ON lc.lawyer_user_id = c.lawyer_id
JOIN app_private.account_roles lr ON lr.user_id = c.lawyer_id
JOIN public.lawyer_public_profiles lp ON lp.user_id = c.lawyer_id
WHERE s.case_id = '90be07d2-6f25-4073-84ca-b10715c008c6';
SELECT kind::text AS notice_kind, count(*) AS notice_count FROM public.notifications
WHERE related_id = '90be07d2-6f25-4073-84ca-b10715c008c6' GROUP BY kind ORDER BY kind;
SELECT action, count(*) AS event_count FROM app_private.audit_events
WHERE actor_id = '11000000-0000-4000-8000-000000000002' AND target_type = 'lawyer'
  AND target_id = '11000000-0000-4000-8000-000000000016' GROUP BY action ORDER BY action;
SELECT (SELECT count(*) FROM auth.users) AS auth_users,
       (SELECT count(*) FROM public.consultation_requests WHERE status = 'cancelled') AS cancelled_requests,
       (SELECT count(*) FROM public.consultation_requests WHERE status = 'accepted') AS accepted_requests,
       (SELECT count(*) FROM app_private.cases) AS private_cases,
       (SELECT count(*) FROM public.case_shares WHERE withdrawn_at IS NULL) AS active_shares,
       (SELECT count(*) FROM public.case_shares WHERE withdrawn_at IS NOT NULL) AS withdrawn_shares,
       (SELECT count(*) FROM public.notifications) AS notifications,
       (SELECT count(*) FROM app_private.audit_events) AS audit_events;
SELECT md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure)) AS consent_function_fingerprint;

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000001', true);
DO $citizen_privacy$
BEGIN
  IF (SELECT count(*) FROM public.case_shares WHERE case_id = '90be07d2-6f25-4073-84ca-b10715c008c6'
      AND withdrawn_at IS NOT NULL AND title = 'SYNTHETIC SUSPEND-WITHDRAW CASE') <> 1 THEN
    RAISE EXCEPTION 'Citizen cannot read the withdrawn shared case snapshot';
  END IF;
END;
$citizen_privacy$;
RESET ROLE;
ROLLBACK;

-- Also independently check citizen visibility and suspended-lawyer privacy.
\set scenario_slot 06
\ir ../tests/concurrency_scenario_verify.sql

-- Final read-only cross-scenario and synthetic scope verification; no cleanup.
\ir ../tests/concurrency_fixture_result_verify.sql
