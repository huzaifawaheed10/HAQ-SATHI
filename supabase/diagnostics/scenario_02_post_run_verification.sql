-- Count/state-only verification after approved synthetic Scenario 02.
\set ON_ERROR_STOP on
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
DO $check$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.consultation_requests r
    JOIN app_private.lawyer_credentials lc ON lc.lawyer_user_id = r.lawyer_id
    JOIN app_private.account_roles lr ON lr.user_id = r.lawyer_id
    JOIN public.lawyer_public_profiles lp ON lp.user_id = r.lawyer_id
    WHERE r.id = '2f6d02ff-09cf-447a-92f6-9ae2ae385263'
      AND r.citizen_id = '11000000-0000-4000-8000-000000000001'
      AND r.lawyer_id = '11000000-0000-4000-8000-000000000012'
      AND r.status = 'cancelled' AND r.decided_at IS NOT NULL
      AND NOT r.citizen_shares_phone AND NOT r.lawyer_shares_phone
      AND lc.status = 'suspended' AND lr.role = 'lawyer' AND lr.is_active AND NOT lp.is_listed
  ) THEN
    RAISE EXCEPTION 'Scenario 02 request or lawyer state differs from expected';
  END IF;
  IF (SELECT count(*) FROM public.notifications
      WHERE recipient_id = '11000000-0000-4000-8000-000000000001'
        AND related_id = '2f6d02ff-09cf-447a-92f6-9ae2ae385263'
        AND kind = 'consultation_cancelled') <> 1
     OR (SELECT count(*) FROM public.notifications
         WHERE related_id = '2f6d02ff-09cf-447a-92f6-9ae2ae385263'
           AND kind = 'consultation_decided') <> 0
     OR (SELECT count(*) FROM app_private.audit_events
         WHERE actor_id = '11000000-0000-4000-8000-000000000002'
           AND action = 'lawyer_suspended' AND target_type = 'lawyer'
           AND target_id = '11000000-0000-4000-8000-000000000012') <> 1 THEN
    RAISE EXCEPTION 'Scenario 02 notice or audit state differs from expected';
  END IF;
  IF (SELECT count(*) FROM auth.users) <> 8
     OR (SELECT count(*) FROM public.consent_acceptances) <> 8
     OR (SELECT count(*) FROM public.consultation_requests WHERE status = 'accepted') <> 5
     OR (SELECT count(*) FROM public.consultation_requests WHERE status = 'cancelled') <> 1
     OR (SELECT count(*) FROM public.consultation_requests WHERE status = 'sent') <> 0
     OR (SELECT count(*) FROM public.consultation_requests) <> 6
     OR (SELECT count(*) FROM app_private.lawyer_credentials WHERE status = 'verified') <> 4
     OR (SELECT count(*) FROM app_private.lawyer_credentials WHERE status = 'suspended') <> 2
     OR (SELECT count(*) FROM app_private.cases) <> 4
     OR (SELECT count(*) FROM app_private.case_private) <> 4
     OR (SELECT count(*) FROM public.case_shares WHERE withdrawn_at IS NULL) <> 2
     OR (SELECT count(*) FROM public.case_shares) <> 2
     OR (SELECT count(*) FROM public.notifications) <> 20
     OR (SELECT count(*) FROM app_private.audit_events) <> 8
     OR (SELECT count(*) FROM public.reports) <> 0
     OR (SELECT count(*) FROM public.case_updates) <> 0 THEN
    RAISE EXCEPTION 'Scenario 02 overall fixture counts differ from expected';
  END IF;
  IF (SELECT count(*) FROM public.notifications WHERE kind = 'lawyer_application_decided') <> 6
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_received') <> 6
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_decided') <> 5
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'consultation_cancelled') <> 1
     OR (SELECT count(*) FROM public.notifications WHERE kind = 'case_shared') <> 2
     OR (SELECT count(*) FROM app_private.audit_events WHERE action = 'lawyer_application_approve') <> 6
     OR (SELECT count(*) FROM app_private.audit_events WHERE action = 'lawyer_suspended') <> 2 THEN
    RAISE EXCEPTION 'Scenario 02 total notice or audit kinds differ from expected';
  END IF;
  IF md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure))
       <> 'a721bc9eb13339e3c7e3db8c2fc81a7e' THEN
    RAISE EXCEPTION 'Consent-function fingerprint changed';
  END IF;
END;
$check$;

SELECT r.status AS request_status, lc.status AS lawyer_status,
       lr.is_active AS lawyer_account_active, lp.is_listed,
       r.citizen_shares_phone, r.lawyer_shares_phone
FROM public.consultation_requests r
JOIN app_private.lawyer_credentials lc ON lc.lawyer_user_id = r.lawyer_id
JOIN app_private.account_roles lr ON lr.user_id = r.lawyer_id
JOIN public.lawyer_public_profiles lp ON lp.user_id = r.lawyer_id
WHERE r.id = '2f6d02ff-09cf-447a-92f6-9ae2ae385263';

SELECT kind::text AS notice_kind, count(*) AS notice_count
FROM public.notifications WHERE related_id = '2f6d02ff-09cf-447a-92f6-9ae2ae385263'
GROUP BY kind ORDER BY kind;
SELECT action, count(*) AS event_count FROM app_private.audit_events
WHERE actor_id = '11000000-0000-4000-8000-000000000002'
  AND target_type = 'lawyer' AND target_id = '11000000-0000-4000-8000-000000000012'
GROUP BY action ORDER BY action;
SELECT (SELECT count(*) FROM auth.users) AS auth_users,
       (SELECT count(*) FROM public.consultation_requests WHERE status = 'cancelled') AS cancelled_requests,
       (SELECT count(*) FROM public.consultation_requests WHERE status = 'accepted') AS accepted_requests,
       (SELECT count(*) FROM app_private.cases) AS private_cases,
       (SELECT count(*) FROM public.case_shares) AS client_shares,
       (SELECT count(*) FROM public.notifications) AS notifications,
       (SELECT count(*) FROM app_private.audit_events) AS audit_events;
SELECT md5(pg_get_functiondef('app_private.current_consent_version()'::regprocedure)) AS consent_function_fingerprint;
ROLLBACK;

-- Independently test per-scenario RLS privacy and result predicates as well.
\ir ../tests/concurrency_scenario_verify.sql
