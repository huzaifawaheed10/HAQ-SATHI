-- Needs a database without any data, with all migrations applied. Never run it
-- on a hosted project. All rows are synthetic and rolled back at the end.
begin;
create extension if not exists pgtap with schema extensions;
select plan(20);

-- 371 a citizen with a name, 372 one without, 373 and 374 verified lawyers,
-- 375 an administrator, 376 an applicant with requests of their own.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated',
  'request-gaps-' || n || '@haqsathi.test', '', now(),
  '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
from generate_series(371, 376) as n;

-- The terms of use are accepted, so that sharing, requests and reports work.
insert into public.terms_acceptances (user_id, terms_version)
select id, app_private.current_terms_version() from auth.users;
insert into public.consent_acceptances (user_id, consent_version)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  app_private.current_consent_version()
from generate_series(371, 376) as n;
update app_private.account_roles
set role = 'admin'
where user_id = '00000000-0000-0000-0000-000000000375';
update app_private.account_roles
set role = 'lawyer'
where user_id in (
  '00000000-0000-0000-0000-000000000373',
  '00000000-0000-0000-0000-000000000374'
);
update public.profiles
set display_name = 'Synthetic Citizen', city = 'Synthetic Town'
where user_id in (
  '00000000-0000-0000-0000-000000000371',
  '00000000-0000-0000-0000-000000000376'
);
update public.profiles set display_name = null
where user_id = '00000000-0000-0000-0000-000000000372';
insert into app_private.lawyer_credentials (
  lawyer_user_id, submitted_license, bar_council, verified_license, status,
  reviewed_by, reviewed_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  'SYNTHETIC-' || n, 'Synthetic Bar Council', 'SYNTHETIC-' || n,
  'verified'::app_private.lawyer_application_status,
  '00000000-0000-0000-0000-000000000375'::uuid, now()
from generate_series(373, 374) as n;
insert into app_private.lawyer_credentials (
  lawyer_user_id, submitted_license, bar_council, status
) values (
  '00000000-0000-0000-0000-000000000376', 'SYNTHETIC-376',
  'Synthetic Bar Council', 'pending'
);
insert into public.lawyer_public_profiles (user_id, city, available, is_listed)
select ('00000000-0000-0000-0000-000000000' || n)::uuid, 'Synthetic City', true, true
from generate_series(373, 374) as n;

select ok(not has_function_privilege('anon', function_name, 'execute'),
  'guests cannot call ' || function_name)
from unnest(array[
  'public.cancel_consultation_request(uuid)',
  'public.get_my_request_citizens()'
]) as function_name;
select ok(has_function_privilege('authenticated', function_name, 'execute'),
  'signed-in users can call ' || function_name)
from unnest(array[
  'public.cancel_consultation_request(uuid)',
  'public.get_my_request_citizens()'
]) as function_name;

-- A name.
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000372';
select throws_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000373', 'consultation', 'Synthetic request.',
    false, '00000000-0000-0000-0000-000000000701', array[]::text[])$$,
  'PT422', null, 'a request needs a name'
);

-- One open request per lawyer.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000371';
do $$
begin
  perform set_config('haqsathi_test.first', public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000373', 'consultation', 'Synthetic request.',
    false, '00000000-0000-0000-0000-000000000702', array[]::text[])::text, true);
end;
$$;
select throws_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000373', 'legal_issue', 'Synthetic other.',
    false, '00000000-0000-0000-0000-000000000703', array[]::text[])$$,
  'PT409', null, 'a second open request to the same lawyer is refused'
);
select is(public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000373', 'consultation', 'Synthetic request.',
    false, '00000000-0000-0000-0000-000000000702', array[]::text[])::text,
  current_setting('haqsathi_test.first'),
  'sending the first one again is still confirmed');
select lives_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000374', 'consultation', 'Synthetic request.',
    false, '00000000-0000-0000-0000-000000000704', array[]::text[])$$,
  'another lawyer can get a request'
);

-- The lawyer sees the name and city, of their own requests only.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000373';
select results_eq(
  $$select display_name, city from public.get_my_request_citizens()$$,
  $$values ('Synthetic Citizen'::text, 'Synthetic Town'::text)$$,
  'the lawyer sees the name and city of a new request'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000371';
select is((select count(*)::integer from public.get_my_request_citizens()), 0,
  'a citizen gets no names');

-- Cancel.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000372';
select throws_ok(
  $$select public.cancel_consultation_request(
    current_setting('haqsathi_test.first')::uuid)$$,
  '42501', null, 'another person cannot cancel the request'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000371';
select lives_ok(
  $$select public.cancel_consultation_request(
    current_setting('haqsathi_test.first')::uuid)$$,
  'the citizen cancels a request without an answer'
);
select throws_ok(
  $$select public.cancel_consultation_request(
    current_setting('haqsathi_test.first')::uuid)$$,
  '55000', null, 'it cannot be cancelled twice'
);
select lives_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000373', 'consultation', 'Synthetic again.',
    false, '00000000-0000-0000-0000-000000000705', array[]::text[])$$,
  'after it a new request can be sent'
);
reset role;
select is(
  (select count(*)::integer from public.notifications
   where recipient_id = '00000000-0000-0000-0000-000000000373'
     and kind = 'consultation_cancelled'),
  1, 'the lawyer gets a notice about the cancelled request');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000373';
select is((select count(*)::integer from public.get_my_request_citizens()), 1,
  'no name is left on the cancelled request');

-- Approval ends the applicant's own requests.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000376';
select lives_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000373', 'consultation', 'Synthetic request.',
    false, '00000000-0000-0000-0000-000000000706', array[]::text[])$$,
  'an applicant can still send a request'
);
reset role;
update app_private.lawyer_credentials
set status = 'verified', verified_license = 'SYNTHETIC-376',
    reviewed_by = '00000000-0000-0000-0000-000000000375', reviewed_at = now()
where lawyer_user_id = '00000000-0000-0000-0000-000000000376';
select is(
  (select count(*)::integer from public.consultation_requests
   where citizen_id = '00000000-0000-0000-0000-000000000376'
     and status = 'cancelled'),
  1, 'approval ends the request of the new lawyer');
select is(
  (select count(*)::integer from public.notifications
   where recipient_id = '00000000-0000-0000-0000-000000000373'
     and kind = 'consultation_cancelled'),
  2, 'the other lawyer is told');
select is(
  (select count(*)::integer from public.consultation_requests
   where citizen_id = '00000000-0000-0000-0000-000000000371'
     and status = 'sent'),
  2, 'other people''s requests stay');

select * from finish();
rollback;
