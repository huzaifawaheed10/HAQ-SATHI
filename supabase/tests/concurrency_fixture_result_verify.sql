-- Read-only final verification after all six scenario transactions complete.
-- Reports synthetic status/counts and boolean comparisons, never private values.
\set ON_ERROR_STOP on
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;

WITH fixtures(slot, lawyer_id, idempotency_key, expected_status, expected_title) AS (
  VALUES
    ('01_accept_first', '11000000-0000-4000-8000-000000000011'::uuid, '22000000-0000-4000-8000-000000000001'::uuid, 'accepted', NULL::text),
    ('02_suspend_first', '11000000-0000-4000-8000-000000000012'::uuid, '22000000-0000-4000-8000-000000000002'::uuid, 'cancelled', NULL::text),
    ('03_edit_first', '11000000-0000-4000-8000-000000000013'::uuid, '22000000-0000-4000-8000-000000000003'::uuid, 'accepted', 'SYNTHETIC EDITED BEFORE SUSPENSION'),
    ('04_suspend_edit_first', '11000000-0000-4000-8000-000000000014'::uuid, '22000000-0000-4000-8000-000000000004'::uuid, 'accepted', 'SYNTHETIC SUSPEND-FIRST CASE'),
    ('05_withdraw_first', '11000000-0000-4000-8000-000000000015'::uuid, '22000000-0000-4000-8000-000000000005'::uuid, 'accepted', 'SYNTHETIC WITHDRAW-FIRST CASE'),
    ('06_suspend_withdraw_first', '11000000-0000-4000-8000-000000000016'::uuid, '22000000-0000-4000-8000-000000000006'::uuid, 'accepted', 'SYNTHETIC SUSPEND-WITHDRAW CASE')
), evaluated AS (
  SELECT fixture.slot,
         request_record.status::text AS request_status,
         credentials.status::text AS lawyer_status,
         NOT lawyer_profile.is_listed AS lawyer_unlisted,
         request_record.status::text = fixture.expected_status AS request_state_ok,
         (SELECT count(*) FROM public.notifications AS notification
          WHERE notification.kind = 'consultation_cancelled'
            AND notification.related_id = request_record.id) AS cancellation_notice_count,
         (SELECT count(*) FROM public.notifications AS notification
          WHERE notification.kind = 'consultation_decided'
            AND notification.related_id = request_record.id) AS decision_notice_count,
         (SELECT count(*) FROM app_private.audit_events AS audit_event
          WHERE audit_event.actor_id = '11000000-0000-4000-8000-000000000002'
            AND audit_event.action = 'lawyer_suspended'
            AND audit_event.target_id = fixture.lawyer_id::text) AS suspension_audit_count,
         CASE fixture.slot
           WHEN '01_accept_first' THEN true
           WHEN '02_suspend_first' THEN true
           WHEN '03_edit_first' THEN EXISTS (
             SELECT 1 FROM app_private.cases AS case_record
             JOIN app_private.case_private AS private_record ON private_record.case_id = case_record.id
             WHERE case_record.accepted_request_id = request_record.id
               AND case_record.title = 'SYNTHETIC EDITED BEFORE SUSPENSION'
               AND case_record.case_type = 'Synthetic Type Updated'
               AND private_record.client_name = 'Synthetic Client 03 Updated'
               AND private_record.notes = 'Synthetic note committed before suspension.'
           )
           WHEN '04_suspend_edit_first' THEN EXISTS (
             SELECT 1 FROM app_private.cases AS case_record
             JOIN app_private.case_private AS private_record ON private_record.case_id = case_record.id
             WHERE case_record.accepted_request_id = request_record.id
               AND case_record.title = 'SYNTHETIC SUSPEND-FIRST CASE'
               AND case_record.case_type = 'Synthetic Case Type'
               AND private_record.client_name = 'Synthetic Client 04'
               AND private_record.notes = 'Synthetic private note for concurrency test.'
           )
           ELSE EXISTS (
             SELECT 1 FROM app_private.cases AS case_record
             JOIN public.case_shares AS share_record ON share_record.case_id = case_record.id
             WHERE case_record.accepted_request_id = request_record.id
               AND share_record.withdrawn_at IS NOT NULL
               AND share_record.title = fixture.expected_title
               AND (SELECT count(*) FROM public.notifications AS notification
                    WHERE notification.kind = 'case_sharing_withdrawn'
                      AND notification.related_id = case_record.id) = 1
           )
         END AS case_or_sharing_state_ok,
         CASE WHEN fixture.slot IN ('05_withdraw_first', '06_suspend_withdraw_first')
           THEN (SELECT count(*) FROM public.notifications AS notification
                 JOIN app_private.cases AS case_record
                   ON case_record.id = notification.related_id
                 WHERE notification.kind = 'case_sharing_withdrawn'
                   AND case_record.accepted_request_id = request_record.id)
           ELSE 0
         END AS withdrawal_notice_count
  FROM fixtures AS fixture
  JOIN public.consultation_requests AS request_record
    ON request_record.citizen_id = '11000000-0000-4000-8000-000000000001'
   AND request_record.lawyer_id = fixture.lawyer_id
   AND request_record.idempotency_key = fixture.idempotency_key
  JOIN app_private.lawyer_credentials AS credentials
    ON credentials.lawyer_user_id = fixture.lawyer_id
  JOIN public.lawyer_public_profiles AS lawyer_profile
    ON lawyer_profile.user_id = fixture.lawyer_id
)
SELECT slot,
       request_status,
       lawyer_status,
       lawyer_unlisted,
       cancellation_notice_count,
       decision_notice_count,
       suspension_audit_count,
       withdrawal_notice_count,
       request_state_ok
         AND lawyer_status = 'suspended'
         AND lawyer_unlisted
         AND suspension_audit_count = 1
         AND cancellation_notice_count = CASE WHEN slot = '02_suspend_first' THEN 1 ELSE 0 END
         AND decision_notice_count = CASE WHEN slot = '02_suspend_first' THEN 0 ELSE 1 END
         AND case_or_sharing_state_ok AS scenario_state_matches
FROM evaluated
ORDER BY slot;

\ir concurrency_fixture_scope_guard.sql

SET LOCAL ROLE authenticated;
DO $private_access_check$
DECLARE
  v_actor uuid;
  v_case_count bigint;
BEGIN
  FOREACH v_actor IN ARRAY ARRAY[
    '11000000-0000-4000-8000-000000000011', '11000000-0000-4000-8000-000000000012',
    '11000000-0000-4000-8000-000000000013', '11000000-0000-4000-8000-000000000014',
    '11000000-0000-4000-8000-000000000015', '11000000-0000-4000-8000-000000000016'
  ]::uuid[] LOOP
    PERFORM set_config('request.jwt.claim.sub', v_actor::text, true);
    SELECT count(*) INTO v_case_count FROM public.get_my_cases();
    IF v_case_count <> 0 THEN
      RAISE EXCEPTION 'A suspended synthetic lawyer can still read private cases';
    END IF;
  END LOOP;
  PERFORM set_config('request.jwt.claim.sub', '11000000-0000-4000-8000-000000000001', true);
  IF (SELECT count(*) FROM public.case_shares) <> 2 THEN
    RAISE EXCEPTION 'Synthetic citizen lost previously shared read-only case history';
  END IF;
END;
$private_access_check$;

RESET ROLE;
ROLLBACK;
