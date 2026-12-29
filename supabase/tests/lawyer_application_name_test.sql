-- Needs a database without any data, with all migrations applied. Never run it
-- on a hosted project. All rows are synthetic and rolled back at the end.
begin;
create extension if not exists pgtap with schema extensions;
select plan(35);

-- 341 to 343 applicants, 344 an applicant without consent, 345 one who applied
-- without a name before it was required, 346 one whose name shows nothing,
-- 349 an administrator.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated',
  'application-name-' || n || '@haqsathi.test', '', now(),
  '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
from generate_series(341, 349) as n;
insert into public.consent_acceptances (user_id, consent_version)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  app_private.current_consent_version()
from generate_series(341, 349) as n
where n <> 344;
update app_private.account_roles
set role = 'admin'
where user_id = '00000000-0000-0000-0000-000000000349';
insert into app_private.lawyer_credentials (
  lawyer_user_id, submitted_license, bar_council
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid, 'SYNTHETIC-' || n,
  'SYNTHETIC BAR'
from generate_series(345, 346) as n;
insert into public.lawyer_public_profiles (user_id)
select ('00000000-0000-0000-0000-000000000' || n)::uuid
from generate_series(345, 346) as n;
update public.profiles
set display_name = U&'\200B\200E'
where user_id = '00000000-0000-0000-0000-000000000346';

-- Who can call what.
select hasnt_function('public', 'submit_lawyer_application', array['text', 'text'],
  'the call without a name is gone');
select ok(
  has_function_privilege('authenticated',
    'public.submit_lawyer_application(text, text, text, text, text, text, bigint)', 'execute'),
  'someone who is signed in can apply');
select ok(
  not has_function_privilege('anon',
    'public.submit_lawyer_application(text, text, text, text, text, text, bigint)', 'execute'),
  'someone who is not signed in cannot apply');
select ok(
  not has_function_privilege('authenticated', 'app_private.is_full_name(text)',
    'execute'),
  'the app cannot call the internal check');
select ok(
  (select bool_and(prosecdef and proconfig = array['search_path=""'])
   from pg_proc
   where oid in (
     'public.submit_lawyer_application(text, text, text, text, text, text, bigint)'::regprocedure,
     'public.review_lawyer_application(uuid, text, text, text)'::regprocedure
   )),
  'both functions run as their owner with an empty search path');

-- What is not a name.
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000341';
select throws_ok(
  format($$select public.submit_lawyer_application(%L, 'SYNTHETIC-341', 'SYNTHETIC BAR')$$,
    refused.name),
  '22023', 'A full name is required', 'refused: ' || refused.what)
from (values
  (null, 'no name'),
  ('', 'an empty name'),
  ('   ', 'only spaces'),
  (U&'\200B\200E', 'only characters that nobody can see'),
  ('0300 0000000', 'only digits'),
  (repeat('a', 121), 'more than 120 characters'),
  (E'Synthetic\nApplicant', 'a name on two lines')
) as refused (name, what);
select is(
  (select display_name from public.profiles
   where user_id = '00000000-0000-0000-0000-000000000341'),
  null, 'a refused application saves no name');
select is(
  (select count(*) from public.get_my_lawyer_application()), 0::bigint,
  'and no application');

-- The name and the application are saved together, or not at all.
select throws_ok(
  $$select public.submit_lawyer_application('Synthetic Applicant', '', 'SYNTHETIC BAR')$$,
  '22023', 'Invalid license application', 'an application needs a licence number');
select is(
  (select display_name from public.profiles
   where user_id = '00000000-0000-0000-0000-000000000341'),
  null, 'without it the name is not saved either');
select lives_ok(
  $$select public.submit_lawyer_application(
    '  Synthetic Applicant  ', 'SYNTHETIC-341', 'SYNTHETIC BAR')$$,
  'an application with a name is accepted');
select is(
  (select display_name from public.profiles
   where user_id = '00000000-0000-0000-0000-000000000341'),
  'Synthetic Applicant', 'its name is saved in the profile');
select is(
  (select display_name from public.lawyer_public_profiles
   where user_id = '00000000-0000-0000-0000-000000000341'),
  'Synthetic Applicant', 'and in the profile that citizens will see');
select is(
  (select status || ' ' || submitted_license
   from public.get_my_lawyer_application()),
  'pending SYNTHETIC-341', 'and the application waits for review');
select throws_ok(
  $$select public.submit_lawyer_application(
    'Another Name', 'SYNTHETIC-341-B', 'SYNTHETIC BAR')$$,
  '23505', null, 'a second application is refused while the first one waits');
select is(
  (select display_name from public.profiles
   where user_id = '00000000-0000-0000-0000-000000000341'),
  'Synthetic Applicant', 'and its name is not saved');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000342';
select lives_ok(
  $$select public.submit_lawyer_application(
    'عائشہ خان', 'SYNTHETIC-342', 'SYNTHETIC BAR')$$,
  'a name in Urdu is accepted');
select is(
  (select display_name from public.lawyer_public_profiles
   where user_id = '00000000-0000-0000-0000-000000000342'),
  'عائشہ خان', 'and saved as it was typed');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000344';
select throws_ok(
  $$select public.submit_lawyer_application(
    'Synthetic Applicant', 'SYNTHETIC-344', 'SYNTHETIC BAR')$$,
  '42501', null, 'without the current consent nobody can apply');
select is(
  (select display_name from public.profiles
   where user_id = '00000000-0000-0000-0000-000000000344'),
  null, 'and the name is not saved');

-- Review. An application of before cannot be approved without a name.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000349';
select throws_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000345', 'approve', null, 'SYNTHETIC-345')$$,
  '55000', 'The applicant has no name',
  'an application without a name cannot be approved');
select throws_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000346', 'approve', null, 'SYNTHETIC-346')$$,
  '55000', 'The applicant has no name',
  'nor one with a name that nobody can see');
reset role;
select is(
  (select jsonb_build_object(
     'status', credentials.status, 'role', account.role, 'listed', lawyer.is_listed,
     'events', (select count(*) from app_private.audit_events),
     'notifications', (select count(*) from public.notifications))
   from app_private.lawyer_credentials as credentials
   join app_private.account_roles as account
     on account.user_id = credentials.lawyer_user_id
   join public.lawyer_public_profiles as lawyer
     on lawyer.user_id = credentials.lawyer_user_id
   where credentials.lawyer_user_id = '00000000-0000-0000-0000-000000000345'),
  '{"status": "pending", "role": "citizen", "listed": false, "events": 0,
    "notifications": 0}'::jsonb,
  'a refused approval changes nothing');
set local role authenticated;
select lives_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000345', 'reject', 'Synthetic: add your name', null)$$,
  'it can be rejected');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000345';
select lives_ok(
  $$select public.submit_lawyer_application(
    'Synthetic Old Name', 'SYNTHETIC-345', 'SYNTHETIC BAR')$$,
  'then the applicant can add a name and apply again');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000349';
select lives_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000345', 'reject', 'Synthetic: check the name', null)$$,
  'it can be rejected once more');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000345';
select lives_ok(
  $$select public.submit_lawyer_application(
    'Synthetic New Name', 'SYNTHETIC-345', 'SYNTHETIC BAR')$$,
  'and the applicant can correct the name');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000349';
select lives_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000345', 'approve', null, 'SYNTHETIC-345')$$,
  'an application with a name can be approved');
select is(
  (select display_name from public.lawyer_public_profiles
   where user_id = '00000000-0000-0000-0000-000000000345' and is_listed),
  'Synthetic New Name', 'and the lawyer is listed under the corrected name');

reset role;
select * from finish();
rollback;
