-- Needs a database without any data, with phone_sharing.sql applied. Never run
-- it on a hosted project. All rows are synthetic and rolled back at the end.
begin;
create extension if not exists pgtap with schema extensions;
select plan(36);

-- 321 the citizen, 322 another citizen, 323 the lawyer, 324 another lawyer,
-- 325 an administrator.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated',
  'sharing-' || n || '@haqsathi.test', '', now(),
  '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
from generate_series(321, 325) as n;

-- The terms of use are accepted, so that sharing, requests and reports work.
insert into public.terms_acceptances (user_id, terms_version)
select id, app_private.current_terms_version() from auth.users;
insert into public.consent_acceptances (user_id, consent_version)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  app_private.current_consent_version()
from generate_series(321, 325) as n;
update app_private.account_roles
set role = 'admin'
where user_id = '00000000-0000-0000-0000-000000000325';
update app_private.account_roles
set role = 'lawyer'
where user_id in (
  '00000000-0000-0000-0000-000000000323',
  '00000000-0000-0000-0000-000000000324'
);
insert into app_private.lawyer_credentials (
  lawyer_user_id, submitted_license, bar_council, verified_license, status,
  reviewed_by, reviewed_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  'SYNTHETIC-' || n, 'Synthetic Bar Council', 'SYNTHETIC-' || n,
  'verified'::app_private.lawyer_application_status,
  '00000000-0000-0000-0000-000000000325'::uuid, now()
from generate_series(323, 324) as n;
insert into public.lawyer_public_profiles (user_id, city, available, is_listed)
select ('00000000-0000-0000-0000-000000000' || n)::uuid, 'Synthetic City', true, true
from generate_series(323, 324) as n;
-- The citizen saves a number later. The lawyer has one.
update app_private.user_contacts
set phone = '+000000323', emergency_phone = '+000000999'
where user_id = '00000000-0000-0000-0000-000000000323';

-- A request needs a name.
update public.profiles set display_name = 'Synthetic Citizen'
where user_id in (
  '00000000-0000-0000-0000-000000000321',
  '00000000-0000-0000-0000-000000000322'
);

-- Who may call what.
select ok(not has_function_privilege('anon', function_name, 'execute'),
  'guests cannot call ' || function_name)
from unnest(array[
  'public.get_my_phone_sharing(uuid)',
  'public.start_my_phone_sharing(uuid)'
]) as function_name;
select ok(has_function_privilege('authenticated', function_name, 'execute'),
  'signed-in users can call ' || function_name)
from unnest(array[
  'public.get_my_phone_sharing(uuid)',
  'public.start_my_phone_sharing(uuid)'
]) as function_name;
select ok(not has_function_privilege('authenticated', function_name, 'execute'),
  'the app cannot call the internal ' || function_name)
from unnest(array[
  'app_private.accepted_request_is_open(uuid)',
  'app_private.stop_phone_sharing_with_case()'
]) as function_name;
select ok(
  (select bool_and(prosecdef and proconfig = array['search_path=""'])
   from pg_proc
   where oid in (
     'public.get_my_phone_sharing(uuid)'::regprocedure,
     'public.start_my_phone_sharing(uuid)'::regprocedure,
     'app_private.accepted_request_is_open(uuid)'::regprocedure,
     'app_private.stop_phone_sharing_with_case()'::regprocedure
   )),
  'every function runs as its owner with an empty search path'
);

-- Before acceptance. The citizen can choose while sending to share the number
-- if the lawyer accepts (design_features_test.sql): that is not sharing it yet.
select throws_ok(
  $$insert into public.consultation_requests (
      citizen_id, lawyer_id, purpose, description, citizen_shares_phone, idempotency_key
    ) values (
      '00000000-0000-0000-0000-000000000321', '00000000-0000-0000-0000-000000000323',
      'consultation', 'Synthetic request.', true, '00000000-0000-0000-0000-000000000401')$$,
  '23514', null,
  'a request that is only sent cannot hold a shared number'
);
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000321';
do $$
begin
  perform set_config('haqsathi_test.request', public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000323', 'consultation', 'Synthetic request.',
    false, '00000000-0000-0000-0000-000000000402', array[]::text[])::text, true);
end;
$$;
-- A second request to the same lawyer, as one sent before the app allowed only
-- one at a time: written by the owner of the database, with nobody signed in.
reset role;
set local request.jwt.claim.sub = '';
do $$
declare
  v_id uuid;
begin
  insert into public.consultation_requests (
    citizen_id, lawyer_id, purpose, description, idempotency_key
  ) values (
    '00000000-0000-0000-0000-000000000321',
    '00000000-0000-0000-0000-000000000323', 'legal_issue',
    'Synthetic second request.', '00000000-0000-0000-0000-000000000403'
  ) returning id into v_id;
  perform set_config('haqsathi_test.other_request', v_id::text, true);
end;
$$;
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000321';
select results_eq(
  $$select * from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  $$values (false, false, false, null::text)$$,
  'before acceptance nothing can be shared'
);
select public.set_my_contacts('+000000321', '+000000998');
select throws_ok(
  $$select public.start_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  '55000', null,
  'the citizen cannot share before the lawyer accepts'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000323';
select throws_ok(
  $$select public.start_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  '55000', null,
  'nor can the lawyer'
);
do $$
begin
  perform public.decide_consultation_request(
    current_setting('haqsathi_test.request')::uuid, 'accepted', false);
  perform public.decide_consultation_request(
    current_setting('haqsathi_test.other_request')::uuid, 'accepted', false);
end;
$$;

-- After acceptance it is off, until each person switches on their own.
select results_eq(
  $$select * from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  $$values (true, true, false, null::text)$$,
  'acceptance alone shares nothing with the lawyer'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000321';
select results_eq(
  $$select * from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  $$values (true, true, false, null::text)$$,
  'nor with the citizen'
);
select public.set_my_contacts(null, '+000000998');
select throws_ok(
  $$select public.start_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  '55000', 'Save a phone number before sharing it',
  'without a saved number there is nothing to share'
);
select public.set_my_contacts('+000000321', '+000000998');
select lives_ok(
  $$select public.start_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  'the citizen shares their own number'
);
select results_eq(
  $$select * from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  $$values (true, true, true, null::text)$$,
  'that does not show the citizen the number of the lawyer'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000323';
select results_eq(
  $$select * from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  $$values (true, true, false, '+000000321'::text)$$,
  'the lawyer sees the number, never the emergency number'
);
select results_eq(
  $$select * from public.get_my_phone_sharing(
    current_setting('haqsathi_test.other_request')::uuid)$$,
  $$values (true, true, false, null::text)$$,
  'another request between the same two people stays without a number'
);

-- Nobody else.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000322';
select throws_ok(
  $$select * from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  '42501', null, 'another citizen cannot read it');
select throws_ok(
  $$select public.start_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  '42501', null, 'another citizen cannot switch it on');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000324';
select throws_ok(
  $$select * from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  '42501', null, 'another lawyer cannot read it');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000325';
select throws_ok(
  $$select * from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  '42501', null, 'an administrator cannot read it');
set local request.jwt.claim.sub = '';
select throws_ok(
  $$select * from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  '28000', null, 'without a signed-in user there is no answer');

-- Off hides the number at once, and it can be switched on again.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000321';
select lives_ok(
  $$select public.withdraw_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  'the citizen switches it off'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000323';
select results_eq(
  $$select other_phone from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  $$values (null::text)$$,
  'the lawyer no longer sees the number'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000321';
select lives_ok(
  $$select public.start_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  'the citizen can share again'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000323';
select lives_ok(
  $$select public.start_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  'the lawyer shares too'
);
select results_eq(
  $$select * from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  $$values (true, true, true, '+000000321'::text)$$,
  'both numbers are shared'
);

-- Two cases come from the request. It ends when the second one closes.
do $$
declare
  v_case_id uuid;
begin
  for n in 1..2 loop
    v_case_id := public.create_case(
      current_setting('haqsathi_test.request')::uuid, 'Synthetic case ' || n,
      'Synthetic client', 'Synthetic court', 'Synthetic type', null, null, null,
      0, 'free', false);
    perform set_config('haqsathi_test.case_' || n, v_case_id::text, true);
  end loop;
end;
$$;
select lives_ok(
  $test$do $$
  declare
    v_stage public.case_stage;
  begin
    foreach v_stage in array enum_range('hearing'::public.case_stage, null) loop
      perform public.advance_case_stage(
        current_setting('haqsathi_test.case_1')::uuid, v_stage);
    end loop;
  end;
  $$ $test$,
  'the first case closes'
);
select results_eq(
  $$select can_share, shares_phone, other_phone from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  $$values (true, true, '+000000321'::text)$$,
  'the other case keeps the request open'
);
select lives_ok(
  $test$do $$
  declare
    v_stage public.case_stage;
  begin
    foreach v_stage in array enum_range('hearing'::public.case_stage, null) loop
      perform public.advance_case_stage(
        current_setting('haqsathi_test.case_2')::uuid, v_stage);
    end loop;
  end;
  $$ $test$,
  'the last case closes'
);
select results_eq(
  $$select * from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  $$values (false, true, false, null::text)$$,
  'both numbers are switched off with the request'
);
select throws_ok(
  $$select public.start_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  '55000', null,
  'an ended request cannot be shared on again'
);

reset role;
select is(
  (select count(*)::integer from public.consultation_requests
   where citizen_shares_phone or lawyer_shares_phone),
  0,
  'no number is left shared'
);
select is(
  (select count(*)::integer from app_private.audit_events),
  0,
  'sharing leaves nothing in the audit trail'
);
select throws_ok(
  $$update public.consultation_requests
    set status = 'cancelled', citizen_shares_phone = true,
        citizen_phone_share_withdrawn_at = null
    where id = current_setting('haqsathi_test.request')::uuid$$,
  '23514', null,
  'a request that is not accepted can never hold a shared number'
);

select * from finish();
rollback;
