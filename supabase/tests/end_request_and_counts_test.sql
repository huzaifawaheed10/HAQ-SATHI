-- Needs a database without any data, with all migrations applied. Never run it
-- on a hosted project. All rows are synthetic and rolled back at the end.
begin;
create extension if not exists pgtap with schema extensions;
select plan(56);

-- 361 the citizen, 362 another citizen, 363 the lawyer, 364 another lawyer,
-- 365 an administrator, 366 a citizen without consent.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated',
  'end-request-' || n || '@haqsathi.test', '', now(),
  '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
from generate_series(361, 366) as n;

-- The terms of use are accepted, so that sharing, requests and reports work.
insert into public.terms_acceptances (user_id, terms_version)
select id, app_private.current_terms_version() from auth.users;
insert into public.consent_acceptances (user_id, consent_version)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  app_private.current_consent_version()
from generate_series(361, 365) as n;
update app_private.account_roles
set role = 'admin'
where user_id = '00000000-0000-0000-0000-000000000365';
update app_private.account_roles
set role = 'lawyer'
where user_id in (
  '00000000-0000-0000-0000-000000000363',
  '00000000-0000-0000-0000-000000000364'
);
insert into app_private.lawyer_credentials (
  lawyer_user_id, submitted_license, bar_council, verified_license, status,
  reviewed_by, reviewed_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  'SYNTHETIC-' || n, 'Synthetic Bar Council', 'SYNTHETIC-' || n,
  'verified'::app_private.lawyer_application_status,
  '00000000-0000-0000-0000-000000000365'::uuid, now()
from generate_series(363, 364) as n;
insert into public.lawyer_public_profiles (user_id, city, available, is_listed)
select ('00000000-0000-0000-0000-000000000' || n)::uuid, 'Synthetic City', true, true
from generate_series(363, 364) as n;
update app_private.user_contacts
set phone = '+000000' || right(user_id::text, 3)
where user_id in (
  '00000000-0000-0000-0000-000000000361',
  '00000000-0000-0000-0000-000000000363',
  '00000000-0000-0000-0000-000000000364'
);

-- Requests: 1 to 4 and 6 to the lawyer, 5 to the other lawyer. All but 1 are
-- accepted. Numbers are shared on 2, 3, 4 and 5.
insert into public.consultation_requests (
  id, citizen_id, lawyer_id, purpose, description, status, idempotency_key,
  decided_at, citizen_shares_phone, lawyer_shares_phone
)
select ('00000000-0000-0000-0000-00000000060' || n)::uuid,
  '00000000-0000-0000-0000-000000000361',
  ('00000000-0000-0000-0000-00000000036' || case n when 5 then 4 else 3 end)::uuid,
  'consultation', 'Synthetic request ' || n,
  (case n when 1 then 'sent' else 'accepted' end)::public.consultation_status,
  gen_random_uuid(), case when n > 1 then now() - interval '1 day' end,
  n between 2 and 5, n between 2 and 5
from generate_series(1, 6) as n;

-- Who can call what.
select ok(not has_function_privilege('anon', function_name, 'execute'),
  'guests cannot call ' || function_name)
from unnest(array[
  'public.can_end_consultation_request(uuid)',
  'public.end_consultation_request(uuid)',
  'public.count_article_opening(text)',
  'public.admin_get_article_openings()'
]) as function_name;
select ok(has_function_privilege('authenticated', function_name, 'execute'),
  'signed-in users can call ' || function_name)
from unnest(array[
  'public.can_end_consultation_request(uuid)',
  'public.end_consultation_request(uuid)',
  'public.count_article_opening(text)',
  'public.admin_get_article_openings()'
]) as function_name;
select ok(
  (select bool_and(prosecdef and proconfig = array['search_path=""'])
   from pg_proc
   where oid in (
     'public.can_end_consultation_request(uuid)'::regprocedure,
     'public.end_consultation_request(uuid)'::regprocedure,
     'public.count_article_opening(text)'::regprocedure,
     'public.admin_get_article_openings()'::regprocedure
   )),
  'every function runs as its owner with an empty search path');

-- The lawyer list and the profiles.
set local role anon;
set local request.jwt.claim.sub = '';
select throws_ok(format('select 1 from public.%I', table_name), '42501', null,
  'guests cannot read ' || table_name)
from unnest(array[
  'lawyer_public_profiles', 'lawyer_practice_areas', 'lawyer_languages',
  'lawyer_courts'
]) as table_name;
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000362';
select is((select count(*) from public.lawyer_public_profiles), 2::bigint,
  'someone who is signed in reads the list');
select lives_ok(format('select 1 from public.%I', table_name),
  'someone who is signed in can read ' || table_name)
from unnest(array[
  'lawyer_practice_areas', 'lawyer_languages', 'lawyer_courts'
]) as table_name;

-- Who can end a request, and when.
select is(
  public.can_end_consultation_request('00000000-0000-0000-0000-000000000602'),
  false, 'another citizen cannot end it');
select throws_ok(
  $$select public.end_consultation_request('00000000-0000-0000-0000-000000000602')$$,
  '42501', null, 'and is refused');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000364';
select throws_ok(
  $$select public.end_consultation_request('00000000-0000-0000-0000-000000000602')$$,
  '42501', null, 'so is another lawyer');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000365';
select throws_ok(
  $$select public.end_consultation_request('00000000-0000-0000-0000-000000000602')$$,
  '42501', null, 'and an administrator');
set local request.jwt.claim.sub = '';
select throws_ok(
  $$select public.end_consultation_request('00000000-0000-0000-0000-000000000602')$$,
  '28000', null, 'and someone without an account');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000361';
select is(
  public.can_end_consultation_request('00000000-0000-0000-0000-000000000601'),
  false, 'a request that is not answered yet cannot be ended');
select throws_ok(
  $$select public.end_consultation_request('00000000-0000-0000-0000-000000000601')$$,
  '55000', null, 'and is refused');
select is(
  public.can_end_consultation_request('00000000-0000-0000-0000-000000000602'),
  true, 'the citizen can end an accepted one');
select is(
  (select other_phone from public.get_my_phone_sharing(
    '00000000-0000-0000-0000-000000000602')),
  '+000000363', 'before the end the numbers are shared');
select lives_ok(
  $$select public.end_consultation_request('00000000-0000-0000-0000-000000000602')$$,
  'the citizen ends it');
select results_eq(
  $$select * from public.get_my_phone_sharing('00000000-0000-0000-0000-000000000602')$$,
  $$values (false, true, false, null::text)$$,
  'after the end nothing is shared');
select throws_ok(
  $$select public.start_my_phone_sharing('00000000-0000-0000-0000-000000000602')$$,
  '55000', null, 'and nothing can be shared again');
select throws_ok(
  $$select public.end_consultation_request('00000000-0000-0000-0000-000000000602')$$,
  '55000', null, 'a request ends only once');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000363';
select results_eq(
  $$select * from public.get_my_phone_sharing('00000000-0000-0000-0000-000000000602')$$,
  $$values (false, true, false, null::text)$$,
  'the number of the citizen is hidden from the lawyer too');
select throws_ok(
  $$select public.create_case(
    '00000000-0000-0000-0000-000000000602', 'Synthetic case', 'Synthetic client',
    'Synthetic court', 'Synthetic type', null, null, null, 0, 'free', false)$$,
  '42501', null, 'no case can be made from an ended request');

-- A case keeps the request, and ends it itself.
do $$
begin
  perform public.create_case(
    '00000000-0000-0000-0000-000000000606', 'Synthetic case', 'Synthetic client',
    'Synthetic court', 'Synthetic type', null, null, null, 0, 'free', false);
end;
$$;
select is(
  public.can_end_consultation_request('00000000-0000-0000-0000-000000000606'),
  false, 'a request with a case cannot be ended');
select throws_ok(
  $$select public.end_consultation_request('00000000-0000-0000-0000-000000000606')$$,
  '55000', null, 'and is refused');

-- The lawyer, whose consent is not current any more.
reset role;
delete from public.consent_acceptances
where user_id = '00000000-0000-0000-0000-000000000363';
set local role authenticated;
select lives_ok(
  $$select public.end_consultation_request('00000000-0000-0000-0000-000000000603')$$,
  'the lawyer can end one too, also before accepting a new consent text');
reset role;
insert into public.consent_acceptances (user_id, consent_version)
values ('00000000-0000-0000-0000-000000000363', app_private.current_consent_version());
select results_eq(
  $$select id, status::text, citizen_shares_phone or lawyer_shares_phone,
      citizen_phone_share_withdrawn_at is not null
        and lawyer_phone_share_withdrawn_at is not null,
      decided_at = now()
    from public.consultation_requests
    where id in ('00000000-0000-0000-0000-000000000602',
      '00000000-0000-0000-0000-000000000603')
    order by id$$,
  $$values
    ('00000000-0000-0000-0000-000000000602'::uuid, 'cancelled', false, true, true),
    ('00000000-0000-0000-0000-000000000603'::uuid, 'cancelled', false, true, true)$$,
  'both are cancelled, with both numbers switched off');
select results_eq(
  $$select recipient_id, kind::text, related_id from public.notifications
    order by related_id$$,
  $$values
    ('00000000-0000-0000-0000-000000000363'::uuid, 'consultation_cancelled',
      '00000000-0000-0000-0000-000000000602'::uuid),
    ('00000000-0000-0000-0000-000000000361'::uuid, 'consultation_cancelled',
      '00000000-0000-0000-0000-000000000603'::uuid)$$,
  'only the other person is told, once');

-- A suspension.
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000365';
select lives_ok(
  $$select public.admin_suspend_lawyer(
    '00000000-0000-0000-0000-000000000363', 'Synthetic reason')$$,
  'the lawyer is suspended');
reset role;
select results_eq(
  $$select id, status::text, citizen_shares_phone, lawyer_shares_phone
    from public.consultation_requests
    where id in ('00000000-0000-0000-0000-000000000604',
      '00000000-0000-0000-0000-000000000605')
    order by id$$,
  $$values
    ('00000000-0000-0000-0000-000000000604'::uuid, 'accepted', false, false),
    ('00000000-0000-0000-0000-000000000605'::uuid, 'accepted', true, true)$$,
  'sharing with this lawyer is off, with the other lawyer it is still on');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000361';
select results_eq(
  $$select * from public.get_my_phone_sharing('00000000-0000-0000-0000-000000000604')$$,
  $$values (false, true, false, null::text)$$,
  'the citizen cannot share with a suspended lawyer');
select throws_ok(
  $$select public.start_my_phone_sharing('00000000-0000-0000-0000-000000000604')$$,
  '55000', 'Phone sharing needs two active accounts', 'and is refused');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000365';
select lives_ok(
  $$select public.admin_reinstate_lawyer(
    '00000000-0000-0000-0000-000000000363', 'Synthetic reason', false)$$,
  'the suspension is lifted');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000361';
select results_eq(
  $$select * from public.get_my_phone_sharing('00000000-0000-0000-0000-000000000604')$$,
  $$values (true, true, false, null::text)$$,
  'sharing is still off');
select lives_ok(
  $$select public.start_my_phone_sharing('00000000-0000-0000-0000-000000000604')$$,
  'and each person can switch it on again');

-- Openings of an article.
reset role;
select columns_are('app_private', 'article_openings',
  array['article_no', 'opened_on', 'openings'],
  'the count holds nothing about a person');
select ok(not has_table_privilege(role_name, 'app_private.article_openings',
  'select, insert, update, delete'), role_name || ' cannot reach the table')
from unnest(array['anon', 'authenticated']) as role_name;
set local role authenticated;
select throws_ok(
  format('select public.count_article_opening(%L)', wrong), '22023', null,
  'not an article: ' || coalesce(wrong, 'nothing'))
from unnest(array['7', '29', '10a', '', null]) as wrong;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000363';
select throws_ok(
  $$select public.count_article_opening('10')$$, '42501', null,
  'a lawyer is not counted');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000366';
select throws_ok(
  $$select public.count_article_opening('10')$$, '42501', null,
  'nor someone who has not accepted the consent text');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000361';
do $$
begin
  for n in 1..4 loop
    perform public.count_article_opening('14');
  end loop;
  for n in 1..5 loop
    perform public.count_article_opening('10A');
  end loop;
  for n in 1..205 loop
    perform public.count_article_opening('10');
  end loop;
end;
$$;
select throws_ok(
  $$select * from public.admin_get_article_openings()$$, '42501', null,
  'a citizen cannot read the counts');
reset role;
insert into app_private.article_openings (article_no, opened_on, openings)
select article_no, (now() at time zone 'Asia/Karachi')::date - days_ago, openings
from (values ('9', 30, 200), ('10A', 29, 2), ('14', 30, 1)) as earlier
  (article_no, days_ago, openings);
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000365';
select results_eq(
  $$select * from public.admin_get_article_openings()$$,
  $$values ('10', 200::bigint), ('10A', 7::bigint)$$,
  'the last 30 days, at most 200 a day, and nothing below five');

reset role;
select * from finish();
rollback;
