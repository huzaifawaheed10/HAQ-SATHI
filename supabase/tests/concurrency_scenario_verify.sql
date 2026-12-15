-- Read-only state verification after one completed scenario. This cannot prove
-- blocking, SQLSTATE, or transaction order: keep separate session evidence.
\set ON_ERROR_STOP on
\if :{?scenario_slot}
\else
  DO $missing_slot$ BEGIN
    RAISE EXCEPTION 'Pass -v scenario_slot=01 (through 06)';
  END; $missing_slot$;
\endif
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;

WITH fixture(slot, lawyer_id, request_key, expected_status) AS (
  VALUES
    ('01', '11000000-0000-4000-8000-000000000011'::uuid, '22000000-0000-4000-8000-000000000001'::uuid, 'accepted'),
    ('02', '11000000-0000-4000-8000-000000000012'::uuid, '22000000-0000-4000-8000-000000000002'::uuid, 'cancelled'),
    ('03', '11000000-0000-4000-8000-000000000013'::uuid, '22000000-0000-4000-8000-000000000003'::uuid, 'accepted'),
    ('04', '11000000-0000-4000-8000-000000000014'::uuid, '22000000-0000-4000-8000-000000000004'::uuid, 'accepted'),
    ('05', '11000000-0000-4000-8000-000000000015'::uuid, '22000000-0000-4000-8000-000000000005'::uuid, 'accepted'),
    ('06', '11000000-0000-4000-8000-000000000016'::uuid, '22000000-0000-4000-8000-000000000006'::uuid, 'accepted')
), checked AS (
  SELECT f.slot,
    r.id AS request_id,
    c.id AS case_id,
    r.status::text = f.expected_status AS request_ok,
    credentials.status = 'suspended' AND NOT profile.is_listed AS lawyer_ok,
    (SELECT count(*) FROM app_private.audit_events a
     WHERE a.actor_id = '11000000-0000-4000-8000-000000000002'
       AND a.action = 'lawyer_suspended' AND a.target_type = 'lawyer'
       AND a.target_id = f.lawyer_id::text) = 1
      AND (SELECT count(*) FROM app_private.audit_events a
        WHERE a.actor_id = '11000000-0000-4000-8000-000000000002'
          AND a.action = 'lawyer_application_approve' AND a.target_type = 'lawyer'
          AND a.target_id = f.lawyer_id::text) = 1 AS audit_ok,
    (SELECT count(*) FROM public.notifications n
     WHERE n.recipient_id = f.lawyer_id AND n.related_id = f.lawyer_id
       AND n.kind = 'lawyer_application_decided') = 1
      AND (SELECT count(*) FROM public.notifications n
        WHERE n.recipient_id = f.lawyer_id AND n.related_id = r.id
          AND n.kind = 'consultation_received') = 1 AS initial_notices_ok,
    (SELECT count(*) FROM public.notifications n
     WHERE n.recipient_id = '11000000-0000-4000-8000-000000000001'
       AND n.related_id = r.id AND n.kind = 'consultation_cancelled')
       = CASE WHEN f.slot = '02' THEN 1 ELSE 0 END AS cancellation_ok,
    (SELECT count(*) FROM public.notifications n
     WHERE n.recipient_id = '11000000-0000-4000-8000-000000000001'
       AND n.related_id = r.id AND n.kind = 'consultation_decided')
       = CASE WHEN f.slot = '02' THEN 0 ELSE 1 END AS decision_ok,
    CASE f.slot
      WHEN '01' THEN c.id IS NULL
      WHEN '02' THEN c.id IS NULL
      WHEN '03' THEN c.title = 'SYNTHETIC EDITED BEFORE SUSPENSION'
        AND c.court = 'Synthetic Court Updated' AND c.case_type = 'Synthetic Type Updated'
        AND c.hearing_at = c.updated_at + interval '21 days'
        AND p.client_name = 'Synthetic Client 03 Updated'
        AND p.notes = 'Synthetic note committed before suspension.'
        AND p.reminder_minutes = 30 AND p.fee_amount_paisa = 90000
      WHEN '04' THEN c.title = 'SYNTHETIC SUSPEND-FIRST CASE'
        AND c.court = 'Synthetic Court' AND c.case_type = 'Synthetic Case Type'
        AND c.hearing_at = c.created_at + interval '14 days'
        AND p.client_name = 'Synthetic Client 04'
        AND p.notes = 'Synthetic private note for concurrency test.'
        AND p.reminder_minutes = 30 AND p.fee_amount_paisa = 90000
      ELSE share_record.case_id IS NOT NULL AND share_record.withdrawn_at IS NOT NULL
        AND share_record.citizen_id = '11000000-0000-4000-8000-000000000001'
        AND share_record.lawyer_user_id = f.lawyer_id
        AND share_record.title = CASE WHEN f.slot = '05'
          THEN 'SYNTHETIC WITHDRAW-FIRST CASE' ELSE 'SYNTHETIC SUSPEND-WITHDRAW CASE' END
        AND share_record.court = 'Synthetic Court' AND share_record.stage = 'filed'
        AND share_record.hearing_at = c.created_at + interval '14 days'
        AND (SELECT count(*) FROM public.notifications n
          WHERE n.recipient_id = '11000000-0000-4000-8000-000000000001'
            AND n.related_id = c.id AND n.kind = 'case_shared') = 1
        AND (SELECT count(*) FROM public.notifications n
          WHERE n.recipient_id = '11000000-0000-4000-8000-000000000001'
            AND n.related_id = c.id AND n.kind = 'case_sharing_withdrawn') = 1
    END AS case_ok
  FROM fixture f
  LEFT JOIN public.consultation_requests r
    ON r.citizen_id = '11000000-0000-4000-8000-000000000001'
   AND r.lawyer_id = f.lawyer_id AND r.idempotency_key = f.request_key
  LEFT JOIN app_private.lawyer_credentials credentials ON credentials.lawyer_user_id = f.lawyer_id
  LEFT JOIN public.lawyer_public_profiles profile ON profile.user_id = f.lawyer_id
  LEFT JOIN app_private.cases c ON c.accepted_request_id = r.id AND c.lawyer_id = f.lawyer_id
  LEFT JOIN app_private.case_private p ON p.case_id = c.id
  LEFT JOIN public.case_shares share_record ON share_record.case_id = c.id
  WHERE f.slot = :'scenario_slot'
)
SELECT count(*) = 1 AND coalesce(bool_and(
  request_ok AND lawyer_ok AND audit_ok AND initial_notices_ok
  AND cancellation_ok AND decision_ok AND case_ok
), false) AS scenario_state_ok
FROM checked
\gset

\if :scenario_state_ok
\else
  DO $scenario_failure$ BEGIN
    RAISE EXCEPTION 'Scenario state checks failed; stop and inspect read-only evidence';
  END; $scenario_failure$;
\endif

SELECT set_config('haqsathi_test.scenario_slot', :'scenario_slot', true);
SET LOCAL ROLE authenticated;
DO $privacy_check$
DECLARE
  v_slot text := current_setting('haqsathi_test.scenario_slot');
  v_lawyer uuid;
  v_case uuid;
BEGIN
  v_lawyer := CASE v_slot
    WHEN '01' THEN '11000000-0000-4000-8000-000000000011'::uuid
    WHEN '02' THEN '11000000-0000-4000-8000-000000000012'::uuid
    WHEN '03' THEN '11000000-0000-4000-8000-000000000013'::uuid
    WHEN '04' THEN '11000000-0000-4000-8000-000000000014'::uuid
    WHEN '05' THEN '11000000-0000-4000-8000-000000000015'::uuid
    WHEN '06' THEN '11000000-0000-4000-8000-000000000016'::uuid
  END;
  PERFORM set_config('request.jwt.claim.sub', v_lawyer::text, true);
  IF (SELECT count(*) FROM public.get_my_cases()) <> 0 THEN
    RAISE EXCEPTION 'Suspended lawyer can still read private case data';
  END IF;
  IF v_slot IN ('05', '06') THEN
    v_case := CASE v_slot
      WHEN '05' THEN 'e2d2897c-9ce5-49cf-b933-d5fdbedec4a8'::uuid
      WHEN '06' THEN '90be07d2-6f25-4073-84ca-b10715c008c6'::uuid
    END;
    PERFORM set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000001', true);
    IF (SELECT count(*) FROM public.case_shares
        WHERE case_id = v_case AND withdrawn_at IS NOT NULL) <> 1 THEN
      RAISE EXCEPTION 'Citizen cannot read the withdrawn shared case history';
    END IF;
  END IF;
END;
$privacy_check$;
RESET ROLE;
\echo 'Scenario state checks passed; independently verify blocking, SQLSTATE and transaction evidence.'
ROLLBACK;
