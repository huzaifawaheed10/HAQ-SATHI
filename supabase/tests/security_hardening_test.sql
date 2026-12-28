-- Needs a database without any data, with security_hardening.sql applied. Never
-- run it on a hosted project. All rows are synthetic and rolled back at the
-- end.
begin;
create extension if not exists pgtap with schema extensions;
select plan(32);

-- 421 and 422 citizens, 423 a pending applicant, 424 a rejected applicant,
-- 425 to 428 and 431 to 437 lawyers, 429 an administrator. A citizen has one
-- open request per lawyer (request_gaps), so ten in a day need ten lawyers.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated',
  'hardening-' || n || '@haqsathi.test', '', now(),
  '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
from generate_series(421, 437) as n;
insert into public.consent_acceptances (user_id, consent_version)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  app_private.current_consent_version()
from generate_series(421, 437) as n;
insert into public.terms_acceptances (user_id, terms_version)
select id, app_private.current_terms_version() from auth.users;
update public.profiles
set display_name = 'Synthetic ' || right(user_id::text, 3)
where user_id::text like '00000000-0000-0000-0000-00000000042_';
update app_private.account_roles
set role = 'admin'
where user_id = '00000000-0000-0000-0000-000000000429';
update app_private.account_roles
set role = 'lawyer'
where user_id in (
  select ('00000000-0000-0000-0000-000000000' || n)::uuid
  from unnest(array[425, 426, 427, 428, 431, 432, 433, 434, 435, 436, 437]) as n
);
insert into app_private.lawyer_credentials (
  lawyer_user_id, submitted_license, bar_council, verified_license, status,
  rejection_reason, reviewed_by, reviewed_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  'SYNTHETIC-' || n, 'Synthetic Bar Council',
  case when n >= 425 then 'SYNTHETIC-' || n end,
  (case n when 423 then 'pending' when 424 then 'rejected' else 'verified' end)
    ::app_private.lawyer_application_status,
  case n when 424 then 'Synthetic reason.' end,
  case when n > 423 then '00000000-0000-0000-0000-000000000429'::uuid end,
  case when n > 423 then now() end
from unnest(array[423, 424, 425, 426, 427, 428, 431, 432, 433, 434, 435, 436, 437]) as n;
insert into public.lawyer_public_profiles (
  user_id, display_name, city, available, is_listed
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid, 'Synthetic ' || n,
  'Synthetic City', true, true
from unnest(array[425, 426, 427, 428, 431, 432, 433, 434, 435, 436, 437]) as n;

-- Internal functions.
select ok(not has_function_privilege('authenticated', function_name, 'execute'),
  'the app cannot call ' || function_name)
from unnest(array[
  'app_private.keep_reviewed_lawyer_name()',
  'app_private.limit_consultation_requests()',
  'app_private.limit_reports()'
]) as function_name;

select ok(
  (select bool_and(prosecdef and proconfig = array['search_path=""'])
   from pg_proc
   where oid in (
     'app_private.keep_reviewed_lawyer_name()'::regprocedure,
     'app_private.limit_consultation_requests()'::regprocedure,
     'app_private.limit_reports()'::regprocedure
   )),
  'every function runs as its owner with an empty search path'
);

-- 1. The name.
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000421';
select lives_ok(
  $$update public.profiles set display_name = 'New Name'
    where user_id = '00000000-0000-0000-0000-000000000421'$$,
  'a citizen can change the name'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000423';
select throws_ok(
  $$update public.profiles set display_name = 'New Name'
    where user_id = '00000000-0000-0000-0000-000000000423'$$,
  '42501', null, 'an applicant under review cannot change the name'
);
select lives_ok(
  $$update public.profiles set display_name = 'Synthetic 423', city = 'Synthetic Town'
    where user_id = '00000000-0000-0000-0000-000000000423'$$,
  'an applicant can save the profile with the same name'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000424';
select lives_ok(
  $$update public.profiles set display_name = 'New Name'
    where user_id = '00000000-0000-0000-0000-000000000424'$$,
  'a rejected applicant can correct the name'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000425';
select throws_ok(
  $$update public.profiles set display_name = 'New Name'
    where user_id = '00000000-0000-0000-0000-000000000425'$$,
  '42501', null, 'a verified lawyer cannot change the name'
);
select is(
  (select display_name from public.lawyer_public_profiles
   where user_id = '00000000-0000-0000-0000-000000000425'),
  'Synthetic 425', 'the public name is the one that was checked'
);
reset role;
set local request.jwt.claim.sub = '';
select lives_ok(
  $$update public.profiles set display_name = 'Checked Name'
    where user_id = '00000000-0000-0000-0000-000000000425'$$,
  'the owner of the database can correct a name'
);
select is(
  (select display_name from public.lawyer_public_profiles
   where user_id = '00000000-0000-0000-0000-000000000425'),
  'Checked Name', 'and the directory follows'
);

-- 2. Limits. The first function sends request number p_n to lawyer p_lawyer.
create function pg_temp.send(p_n integer, p_lawyer integer)
returns uuid
language sql
as $$
  select public.submit_consultation_request(
    ('00000000-0000-0000-0000-000000000' || p_lawyer)::uuid, 'consultation',
    'Synthetic request ' || p_n, false,
    ('00000000-0000-0000-0000-000000001' || lpad(p_n::text, 3, '0'))::uuid,
    array[]::text[]
  );
$$;
create function pg_temp.report(p_lawyer integer)
returns void
language sql
as $$
  insert into public.reports (reporter_id, lawyer_id, reason)
  values ('00000000-0000-0000-0000-000000000421',
    ('00000000-0000-0000-0000-000000000' || p_lawyer)::uuid, 'Synthetic');
$$;
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000421';
select lives_ok('select pg_temp.send(1, 425)', 'a request can be sent');
select throws_ok('select pg_temp.send(2, 425)', 'PT409', null,
  'a second one waits until the first is closed');
select lives_ok('select pg_temp.send(1, 425)',
  'a request that arrived is still confirmed when it is sent again');
select lives_ok(
  $$select public.cancel_consultation_request(id)
    from public.consultation_requests
    where lawyer_id = '00000000-0000-0000-0000-000000000425'$$,
  'a request without an answer can be cancelled');
select lives_ok('select pg_temp.send(2, 425)', 'and sent again');
select lives_ok(
  $$select pg_temp.send(position::integer + 2, lawyer)
    from unnest(array[426, 427, 428, 431, 432, 433, 434, 435])
      with ordinality as waiting (lawyer, position)$$,
  'ten requests can be sent in a day'
);
select throws_ok('select pg_temp.send(11, 436)', 'PT429', null,
  'one more on that day is refused');
select lives_ok(
  $$select public.cancel_consultation_request(id)
    from public.consultation_requests
    where lawyer_id = '00000000-0000-0000-0000-000000000426'$$,
  'one of them is cancelled');
select throws_ok('select pg_temp.send(12, 426)', 'PT429', null,
  'a cancelled request still counts, so cancelling makes no room');
select is(
  (select count(*) from public.consultation_requests), 10::bigint,
  'a refused request leaves nothing behind'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000422';
select lives_ok('select pg_temp.send(13, 425)',
  'another citizen is not affected');
reset role;
update public.consultation_requests
set created_at = now() - interval '25 hours'
where citizen_id = '00000000-0000-0000-0000-000000000421';
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000421';
select lives_ok('select pg_temp.send(11, 436)',
  'requests of the day before do not count');

-- Reports.
select lives_ok('select pg_temp.report(425) from generate_series(1, 3)',
  'three reports about one lawyer can be open');
select throws_ok('select pg_temp.report(425)', 'PT429', null,
  'a fourth one is refused');
select lives_ok('select pg_temp.report(426 + n / 3) from generate_series(0, 6) as n',
  'ten reports can be sent in a day');
select throws_ok('select pg_temp.report(428)', 'PT429', null,
  'one more on that day is refused');

-- 3. Phone numbers.
select lives_ok($$select public.set_my_contacts('+92 (300) 000-0000', null)$$,
  'a phone number can be saved');
select lives_ok($$select public.set_my_contacts('۰۳۰۰ ۰۰۰۰۰۰۰', '٠٣٠٠-0000000')$$,
  'so can one in Urdu or Arabic digits');
select throws_ok($$select public.set_my_contacts('haqsathi.test/pay', null)$$,
  '23514', null, 'a text cannot be saved as a phone number');
select throws_ok($$select public.set_my_contacts(null, 'haqsathi.test/pay')$$,
  '23514', null, 'nor as the number of the emergency contact');

reset role;
select * from finish();
rollback;
