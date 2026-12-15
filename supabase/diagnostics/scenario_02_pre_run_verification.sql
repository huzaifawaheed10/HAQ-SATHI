-- Read-only baseline before approved Scenario 02. Stop on any mismatch.
\set ON_ERROR_STOP on
\ir scenario_01_post_run_verification.sql

BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
DO $precheck$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.consultation_requests r
    JOIN app_private.lawyer_credentials lc ON lc.lawyer_user_id = r.lawyer_id
    JOIN app_private.account_roles lr ON lr.user_id = r.lawyer_id
    JOIN public.lawyer_public_profiles lp ON lp.user_id = r.lawyer_id
    WHERE r.id = '2f6d02ff-09cf-447a-92f6-9ae2ae385263'
      AND r.idempotency_key = '22000000-0000-4000-8000-000000000002'
      AND r.citizen_id = '11000000-0000-4000-8000-000000000001'
      AND r.lawyer_id = '11000000-0000-4000-8000-000000000012'
      AND r.status = 'sent' AND r.decided_at IS NULL
      AND NOT r.citizen_shares_phone AND NOT r.lawyer_shares_phone
      AND lc.status = 'verified' AND lc.reviewed_by = '11000000-0000-4000-8000-000000000002'
      AND lc.verified_license = lc.submitted_license
      AND lr.role = 'lawyer' AND lr.is_active AND lp.is_listed AND lp.available
      AND EXISTS (SELECT 1 FROM public.consent_acceptances x
                  WHERE x.user_id = r.lawyer_id AND x.consent_version = app_private.current_consent_version())
      AND EXISTS (SELECT 1 FROM public.consent_acceptances x
                  WHERE x.user_id = r.citizen_id AND x.consent_version = app_private.current_consent_version())
  ) OR NOT EXISTS (
    SELECT 1 FROM app_private.account_roles ar
    JOIN public.consent_acceptances consent ON consent.user_id = ar.user_id
    WHERE ar.user_id = '11000000-0000-4000-8000-000000000002'
      AND ar.role = 'admin' AND ar.is_active
      AND consent.consent_version = app_private.current_consent_version()
  ) THEN
    RAISE EXCEPTION 'Scenario 02 participants, consent or pending request differ from baseline';
  END IF;
  IF (SELECT count(*) FROM public.notifications
      WHERE related_id = '2f6d02ff-09cf-447a-92f6-9ae2ae385263'
        AND recipient_id = '11000000-0000-4000-8000-000000000012'
        AND kind = 'consultation_received') <> 1
     OR EXISTS (SELECT 1 FROM public.notifications
                WHERE related_id = '2f6d02ff-09cf-447a-92f6-9ae2ae385263'
                  AND kind IN ('consultation_cancelled', 'consultation_decided'))
     OR EXISTS (SELECT 1 FROM app_private.audit_events
                WHERE action = 'lawyer_suspended' AND target_type = 'lawyer'
                  AND target_id = '11000000-0000-4000-8000-000000000012')
     OR EXISTS (SELECT 1 FROM app_private.cases
                WHERE accepted_request_id = '2f6d02ff-09cf-447a-92f6-9ae2ae385263') THEN
    RAISE EXCEPTION 'Unexpected existing Scenario 02 effects';
  END IF;
END;
$precheck$;

SELECT r.status AS request_status, lc.status AS lawyer_status,
       lr.is_active AS lawyer_account_active, lp.is_listed, lp.available
FROM public.consultation_requests r
JOIN app_private.lawyer_credentials lc ON lc.lawyer_user_id = r.lawyer_id
JOIN app_private.account_roles lr ON lr.user_id = r.lawyer_id
JOIN public.lawyer_public_profiles lp ON lp.user_id = r.lawyer_id
WHERE r.id = '2f6d02ff-09cf-447a-92f6-9ae2ae385263';
ROLLBACK;
