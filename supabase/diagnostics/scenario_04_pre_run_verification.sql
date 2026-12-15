-- Read-only baseline before approved Scenario 04. Stop on any mismatch.
\set ON_ERROR_STOP on
\ir scenario_03_post_run_verification.sql

BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
DO $precheck$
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
      AND p.client_name = 'Synthetic Client 04' AND p.notes = 'Synthetic private note for concurrency test.'
      AND p.reminder_minutes = 30 AND p.fee_amount_paisa = 90000 AND p.payment_status = 'unpaid'
      AND lc.status = 'verified' AND lc.verified_license = lc.submitted_license
      AND lr.role = 'lawyer' AND lr.is_active AND lp.is_listed AND lp.available
      AND EXISTS (SELECT 1 FROM public.consent_acceptances x WHERE x.user_id = c.lawyer_id
                  AND x.consent_version = app_private.current_consent_version())
      AND EXISTS (SELECT 1 FROM public.consent_acceptances x WHERE x.user_id = c.selected_citizen_id
                  AND x.consent_version = app_private.current_consent_version())
  ) OR NOT EXISTS (
    SELECT 1 FROM app_private.account_roles a
    JOIN public.consent_acceptances consent ON consent.user_id = a.user_id
    WHERE a.user_id = '11000000-0000-4000-8000-000000000002'
      AND a.role = 'admin' AND a.is_active
      AND consent.consent_version = app_private.current_consent_version()
  ) THEN
    RAISE EXCEPTION 'Scenario 04 case, participants, consent or original values differ';
  END IF;
  IF EXISTS (SELECT 1 FROM public.case_shares WHERE case_id = '21b59b0a-2b70-4a27-93e5-369971911cac')
     OR EXISTS (SELECT 1 FROM public.case_updates WHERE case_id = '21b59b0a-2b70-4a27-93e5-369971911cac')
     OR EXISTS (SELECT 1 FROM public.notifications WHERE related_id = '21b59b0a-2b70-4a27-93e5-369971911cac')
     OR EXISTS (SELECT 1 FROM app_private.audit_events
                WHERE action = 'lawyer_suspended' AND target_type = 'lawyer'
                  AND target_id = '11000000-0000-4000-8000-000000000014') THEN
    RAISE EXCEPTION 'Unexpected Scenario 04 sharing, notification, update or suspension';
  END IF;
END;
$precheck$;

SELECT c.stage, c.case_type, r.status AS request_status,
       lc.status AS lawyer_status, lr.is_active AS lawyer_active, lp.is_listed,
       EXISTS (SELECT 1 FROM public.case_shares s WHERE s.case_id = c.id) AS case_shared
FROM app_private.cases c
JOIN public.consultation_requests r ON r.id = c.accepted_request_id
JOIN app_private.lawyer_credentials lc ON lc.lawyer_user_id = c.lawyer_id
JOIN app_private.account_roles lr ON lr.user_id = c.lawyer_id
JOIN public.lawyer_public_profiles lp ON lp.user_id = c.lawyer_id
WHERE c.id = '21b59b0a-2b70-4a27-93e5-369971911cac';
ROLLBACK;
