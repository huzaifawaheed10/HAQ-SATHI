-- Read-only baseline before approved Scenario 06. Stop on any mismatch.
\set ON_ERROR_STOP on
\ir scenario_05_post_run_verification.sql

BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
DO $precheck$
BEGIN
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
      AND r.status = 'accepted' AND c.stage = 'filed'
      AND c.title = 'SYNTHETIC SUSPEND-WITHDRAW CASE'
      AND c.court = 'Synthetic Court' AND c.case_type = 'Synthetic Case Type'
      AND c.hearing_at = c.created_at + interval '14 days'
      AND p.client_name = 'Synthetic Client 06' AND p.notes = 'Synthetic private note for concurrency test.'
      AND p.reminder_minutes = 30 AND p.fee_amount_paisa = 90000 AND p.payment_status = 'unpaid'
      AND s.title = c.title AND s.court = c.court AND s.stage = c.stage
      AND s.hearing_at = c.hearing_at AND s.progress_percent = c.progress_percent
      AND s.withdrawn_at IS NULL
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
    RAISE EXCEPTION 'Scenario 06 case, share, participants, consent or original values differ';
  END IF;
  IF (SELECT count(*) FROM public.case_shares WHERE case_id = '90be07d2-6f25-4073-84ca-b10715c008c6') <> 1
     OR EXISTS (SELECT 1 FROM public.case_updates WHERE case_id = '90be07d2-6f25-4073-84ca-b10715c008c6')
     OR (SELECT count(*) FROM public.notifications WHERE related_id = '90be07d2-6f25-4073-84ca-b10715c008c6'
         AND recipient_id = '11000000-0000-4000-8000-000000000001' AND kind = 'case_shared') <> 1
     OR EXISTS (SELECT 1 FROM public.notifications WHERE related_id = '90be07d2-6f25-4073-84ca-b10715c008c6'
                AND kind = 'case_sharing_withdrawn')
     OR EXISTS (SELECT 1 FROM app_private.audit_events WHERE action = 'lawyer_suspended' AND target_type = 'lawyer'
                AND target_id = '11000000-0000-4000-8000-000000000016') THEN
    RAISE EXCEPTION 'Unexpected Scenario 06 share, update, notice or suspension';
  END IF;
END;
$precheck$;

SELECT 'SCENARIO06_SNAPSHOT_HASH=' || md5(jsonb_build_object(
  'case_id', s.case_id, 'lawyer_id', s.lawyer_user_id, 'citizen_id', s.citizen_id,
  'title', s.title, 'court', s.court, 'stage', s.stage::text,
  'hearing_epoch', extract(epoch FROM s.hearing_at), 'progress', s.progress_percent,
  'shared_epoch', extract(epoch FROM s.shared_at))::text) AS shared_snapshot
FROM public.case_shares s WHERE s.case_id = '90be07d2-6f25-4073-84ca-b10715c008c6';

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000001', true);
DO $citizen_precheck$
BEGIN
  IF (SELECT count(*) FROM public.case_shares
      WHERE case_id = '90be07d2-6f25-4073-84ca-b10715c008c6' AND withdrawn_at IS NULL) <> 1 THEN
    RAISE EXCEPTION 'Citizen cannot read the initial shared snapshot';
  END IF;
END;
$citizen_precheck$;
RESET ROLE;
ROLLBACK;
