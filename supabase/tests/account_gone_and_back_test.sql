-- Needs a database without any data, with all migrations applied. Never run it
-- on a hosted project. All rows are synthetic and rolled back at the end.
begin;
create extension if not exists pgtap with schema extensions;
select plan(77);

-- 801, 802, 806, 808 and 809 citizens, 803, 804 and 807 lawyers, 805 an
-- administrator. From 811 on: sign-ups with a Google sign-in.
create function pg_temp.id(n integer)
returns uuid
language sql
immutable
as $$ select ('00000000-0000-0000-0000-000000000' || n)::uuid $$;

-- As the sign-in service makes an account: first the account, then the sign-in.
create function pg_temp.sign_up(n integer, p_google_id text default null)
returns void
language plpgsql
as $$
begin
  insert into auth.users (
    id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at
  ) values (
    pg_temp.id(n), '00000000-0000-0000-0000-000000000000', 'authenticated',
    'authenticated', 'gone-and-back-' || n || '@haqsathi.test', '', now(), '{}',
    jsonb_build_object('full_name', 'Synthetic ' || n), now(), now()
  );
  if p_google_id is not null then
    insert into auth.identities (
      provider_id, user_id, identity_data, provider, last_sign_in_at, created_at,
      updated_at
    ) values (
      p_google_id, pg_temp.id(n), jsonb_build_object('sub', p_google_id), 'google',
      now(), now(), now()
    );
  end if;
end;
$$;
create function pg_temp.accept(n integer)
returns void
language sql
as $$
  insert into public.consent_acceptances (user_id, consent_version)
  values (pg_temp.id(n), app_private.current_consent_version());
  insert into public.terms_acceptances (user_id, terms_version)
  values (pg_temp.id(n), app_private.current_terms_version());
  update public.profiles set display_name = 'Synthetic ' || n
  where user_id = pg_temp.id(n);
$$;
create function pg_temp.request(
  n integer, p_citizen integer, p_lawyer integer, p_status text default 'accepted'
)
returns void
language sql
as $$
  insert into public.consultation_requests (
    id, citizen_id, lawyer_id, purpose, description, status, decided_at,
    idempotency_key, citizen_shares_phone, lawyer_shares_phone
  ) values (
    pg_temp.id(n), pg_temp.id(p_citizen), pg_temp.id(p_lawyer), 'consultation',
    'Synthetic request', p_status::public.consultation_status,
    case p_status when 'accepted' then now() end, gen_random_uuid(),
    p_status = 'accepted', p_status = 'accepted'
  );
$$;
-- A case from a request, shared with the client, with one update.
create function pg_temp.case_from(n integer, p_request integer, p_stage text default 'filed')
returns void
language sql
as $$
  insert into app_private.cases (
    id, lawyer_id, accepted_request_id, selected_citizen_id, title, court,
    case_type, stage, closed_at
  )
  select pg_temp.id(n), lawyer_id, id, citizen_id, 'Synthetic case', 'Synthetic court',
    'Civil', p_stage::public.case_stage, case p_stage when 'closed' then now() end
  from public.consultation_requests where id = pg_temp.id(p_request);
  insert into public.case_shares (case_id, lawyer_user_id, citizen_id, title, court, stage)
  select id, lawyer_id, selected_citizen_id, title, court, stage
  from app_private.cases where id = pg_temp.id(n);
  insert into public.case_updates (case_id, lawyer_user_id, body, visible_to_client)
  select id, lawyer_id, 'Synthetic update', true
  from app_private.cases where id = pg_temp.id(n);
$$;
-- Who was told how often that somebody is not available.
create function pg_temp.told()
returns text
language sql
as $$
  select string_agg(person || ':' || times, ' ' order by person)
  from (
    select right(recipient_id::text, 3) as person, count(*) as times
    from public.notifications
    where kind::text = 'contact_unavailable'
    group by 1
  ) as notices;
$$;

do $$
begin
  for n in 801..809 loop
    perform pg_temp.sign_up(n);
    perform pg_temp.accept(n);
  end loop;
end;
$$;
update app_private.account_roles set role = 'admin' where user_id = pg_temp.id(805);
update app_private.account_roles set role = 'lawyer'
where user_id in (pg_temp.id(803), pg_temp.id(804), pg_temp.id(807));
insert into app_private.lawyer_credentials (
  lawyer_user_id, submitted_license, bar_council, verified_license, status,
  reviewed_by, reviewed_at
)
select pg_temp.id(n), 'SYNTHETIC-' || n, 'Synthetic Bar Council', 'SYNTHETIC-' || n,
  'verified', pg_temp.id(805), now()
from unnest(array[803, 804, 807]) as n;
insert into public.lawyer_public_profiles (user_id, display_name, city, available, is_listed)
select pg_temp.id(n), 'Synthetic ' || n, 'Synthetic City', true, true
from unnest(array[803, 804, 807]) as n;

do $$
begin
  perform pg_temp.request(901, 801, 803);
  perform pg_temp.request(902, 801, 803, 'sent');
  perform pg_temp.request(903, 802, 803);
  perform pg_temp.case_from(953, 903);
  perform pg_temp.request(904, 809, 803);
  perform pg_temp.case_from(954, 904, 'closed');
  perform pg_temp.request(905, 801, 804);
  perform pg_temp.case_from(955, 905);
  perform pg_temp.request(906, 806, 807);
  perform pg_temp.request(907, 806, 807);
  perform pg_temp.case_from(957, 907);
  perform pg_temp.request(908, 808, 807);
  perform pg_temp.case_from(958, 908);
end;
$$;

-- Who can reach what.
select ok(not has_function_privilege('anon',
  'public.get_my_unavailable_contacts()', 'execute'), 'a guest cannot ask who is gone');
select ok(has_function_privilege('authenticated',
  'public.get_my_unavailable_contacts()', 'execute'), 'someone who is signed in can');
select ok(not has_function_privilege('authenticated', function_name, 'execute'),
  'the app cannot call ' || function_name)
from unnest(array[
  'app_private.tell_open_contacts(uuid)',
  'app_private.tell_contacts()',
  'app_private.sign_in_fingerprint(text)',
  'app_private.keep_sign_in_fingerprints()',
  'app_private.recognise_returning_sign_in()',
  'app_private.erase_old_fingerprints()'
]) as function_name;
select ok(not has_table_privilege(role_name, table_name, 'select, insert, update, delete'),
  role_name || ' cannot reach ' || table_name)
from unnest(array[
  'app_private.fingerprint_key', 'app_private.kept_suspensions', 'app_private.kept_blocks'
]) as table_name
cross join unnest(array['anon', 'authenticated']) as role_name;

-- 1. A lawyer is suspended ---------------------------------------------------
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000801';
select is((select count(*) from public.get_my_unavailable_contacts()), 0::bigint,
  'while everybody is there, nobody is gone');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000805';
select lives_ok($$select public.admin_suspend_lawyer(pg_temp.id(803), 'Synthetic reason')$$,
  'a lawyer is suspended');
reset role;
select is(pg_temp.told(), '801:1 802:1',
  'each person with an open accepted request is told once, a closed case does not count');
select is((select count(*) from public.notifications
  where kind::text = 'contact_unavailable' and related_id is not null), 0::bigint,
  'the notice does not say which request');
select results_eq(
  $$select right(id::text, 3), status::text from public.consultation_requests
    where lawyer_id = pg_temp.id(803) order by id$$,
  $$values ('901', 'accepted'), ('902', 'cancelled'), ('903', 'accepted'), ('904', 'accepted')$$,
  'accepted requests stay, the one without an answer is cancelled');

create function pg_temp.gone()
returns setof text
language sql
as $$
  select coalesce('request ' || right(request_id::text, 3), 'case ' || right(case_id::text, 3))
    || case when can_end then ', can end' else '' end
  from public.get_my_unavailable_contacts()
  order by 1;
$$;
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000801';
select results_eq('select pg_temp.gone()', array['request 901, can end'],
  'the client sees which request it is, and only that one');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000802';
select results_eq('select pg_temp.gone()',
  array['case 953, can end', 'request 903, can end'],
  'another client sees the shared case too');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000803';
select is((select count(*) from public.get_my_unavailable_contacts()), 0::bigint,
  'the suspended lawyer is told nothing');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000805';
select lives_ok(
  $$select public.admin_reinstate_lawyer(pg_temp.id(803), 'Synthetic reason', true)$$,
  'the suspension is lifted');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000802';
select is((select count(*) from public.get_my_unavailable_contacts()), 0::bigint,
  'then nobody is gone any more');
select is(public.can_end_consultation_request(pg_temp.id(903)), false,
  'and a request with a case ends with its case again');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000805';
select lives_ok($$select public.admin_suspend_lawyer(pg_temp.id(803), 'Synthetic reason')$$,
  'the lawyer is suspended once more');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000802';
select lives_ok($$select public.end_consultation_request(pg_temp.id(903))$$,
  'the client can end a request that has a case');
select results_eq('select pg_temp.gone()', array['case 953'],
  'the case stays, without that sentence');
select is((select count(*) from public.case_updates), 1::bigint,
  'and what was shared stays readable');
reset role;
select is(pg_temp.told(), '801:2 802:2', 'a new suspension is told again');
select is((select count(*) from public.notifications
  where recipient_id = pg_temp.id(803) and kind = 'consultation_cancelled'
    and related_id = pg_temp.id(903)), 1::bigint,
  'the lawyer finds the end of the request later');

-- 2. A lawyer deletes the account --------------------------------------------
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000804';
select lives_ok('select public.delete_my_account()', 'a lawyer deletes the account');
reset role;
select is(pg_temp.told(), '801:3 802:2', 'the client is told in the same way');
select is((select count(*) from public.notifications
  where recipient_id = pg_temp.id(801)
    and kind in ('consultation_cancelled', 'case_sharing_withdrawn')
    and related_id in (pg_temp.id(905), pg_temp.id(955))), 0::bigint,
  'and not a second time in other words');
select results_eq(
  $$select status::text, lawyer_id = pg_temp.id(804),
      citizen_shares_phone or lawyer_shares_phone
    from public.consultation_requests where id = pg_temp.id(905)$$,
  $$values ('accepted', false, false)$$,
  'the accepted request stays, without the lawyer and without a number');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000801';
select results_eq('select pg_temp.gone()',
  array['case 955, can end', 'request 901, can end', 'request 905, can end'],
  'the app shows the same for a suspended and a deleted account');
select lives_ok($$select public.end_consultation_request(pg_temp.id(905))$$,
  'a request to an account that is gone can be ended');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000803';
select lives_ok('select public.delete_my_account()', 'the suspended lawyer leaves too');
reset role;
select is(pg_temp.told(), '801:3 802:2', 'after a suspension nobody is told again');

-- 3. A citizen is suspended --------------------------------------------------
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000807';
do $$
begin
  perform set_config('haqsathi_test.report', public.report_citizen(
    'Synthetic reason', null, pg_temp.id(906))::text, true);
end;
$$;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000805';
select lives_ok(
  $$select public.admin_resolve_citizen_report(
    current_setting('haqsathi_test.report')::uuid, 'suspend', 'Synthetic decision')$$,
  'a citizen is suspended');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000807';
select results_eq('select pg_temp.gone()',
  array['case 957', 'request 906, can end', 'request 907'],
  'the lawyer sees it on both requests and the case');
reset role;
select is(pg_temp.told(), '801:3 802:2 807:1', 'and is told once');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000805';
select lives_ok($$select public.admin_reinstate_citizen(pg_temp.id(806), 'Synthetic reason')$$,
  'the citizen is reinstated');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000807';
select is((select count(*) from public.get_my_unavailable_contacts()), 0::bigint,
  'then nobody is gone any more');

-- 4. A citizen deletes the account -------------------------------------------
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000808';
select lives_ok('select public.delete_my_account()', 'a citizen deletes the account');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000807';
select results_eq('select pg_temp.gone()', array['case 958'],
  'the request is erased, and the case of the lawyer shows it');
reset role;
select is(pg_temp.told(), '801:3 802:2 807:2', 'the lawyer is told');

-- 5. The sign-in of a suspended citizen --------------------------------------
-- Faults come first: a function that has run keeps the plan of its first run.
set local request.jwt.claim.sub = '';
alter table app_private.kept_suspensions rename to kept_suspensions_away;
select lives_ok($$select pg_temp.sign_up(811, 'google-811')$$,
  'a table that is missing stops nobody from signing up');
alter table app_private.kept_suspensions_away rename to kept_suspensions;
create temporary table saved_key as select * from app_private.fingerprint_key;
delete from app_private.fingerprint_key;
select lives_ok($$select pg_temp.sign_up(812, 'google-812')$$, 'nor does a missing key');
insert into app_private.fingerprint_key select * from saved_key;
alter function app_private.sign_in_fingerprint(text) rename to sign_in_fingerprint_away;
select lives_ok($$select pg_temp.sign_up(813, 'google-813')$$, 'nor a broken function');
alter function app_private.sign_in_fingerprint_away(text) rename to sign_in_fingerprint;
select is((select count(*) from app_private.account_roles
  where user_id in (pg_temp.id(811), pg_temp.id(812), pg_temp.id(813))
    and is_active and role = 'citizen'), 3::bigint, 'all three have an active account');
select ok((select 'lock_timeout=2s' = any (proconfig) from pg_proc
  where oid = 'app_private.recognise_returning_sign_in()'::regprocedure),
  'a sign-up does not wait long for somebody else');
select is((select octet_length(key) from app_private.fingerprint_key), 32,
  'the key was made in this database');

insert into app_private.citizen_suspensions (user_id, reason, suspended_at)
select pg_temp.id(n), 'Synthetic old reason', '2026-01-02 03:04:05+00'
from unnest(array[811, 813]) as n;
update app_private.account_roles set is_active = false
where user_id in (pg_temp.id(811), pg_temp.id(813));
alter table app_private.kept_suspensions rename to kept_suspensions_away;
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000813';
select lives_ok('select public.delete_my_account()',
  'a fault does not stop anyone from deleting the account either');
reset role;
alter table app_private.kept_suspensions_away rename to kept_suspensions;

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000811';
select lives_ok('select public.delete_my_account()', 'a suspended citizen deletes the account');
reset role;
select results_eq(
  $$select reason, suspended_at, left_at, octet_length(fingerprint)
    from app_private.kept_suspensions$$,
  $$values ('Synthetic old reason', '2026-01-02 03:04:05+00'::timestamptz, now(), 32)$$,
  'the reason stays, with a fingerprint');
select ok((select fingerprint not in (
    sha256('google-811'), sha256('google:google-811')
  ) and kept::text !~ 'google|haqsathi|@'
  from app_private.kept_suspensions as kept),
  'which cannot be made without the key, and holds no id and no email');
select lives_ok($$select pg_temp.sign_up(814, 'google-814')$$, 'somebody else signs up');
select is((select is_active from app_private.account_roles where user_id = pg_temp.id(814)),
  true, 'and is not suspended');
select lives_ok($$select pg_temp.sign_up(815, 'google-811')$$,
  'the suspended person signs up again and is not refused');
select results_eq(
  $$select account.is_active, suspension.reason, suspension.suspended_at
    from app_private.account_roles as account
    join app_private.citizen_suspensions as suspension using (user_id)
    where user_id = pg_temp.id(815)$$,
  $$values (false, 'Synthetic old reason', '2026-01-02 03:04:05+00'::timestamptz)$$,
  'the new account is suspended as the old one was');
select is((select count(*) from app_private.kept_suspensions), 0::bigint,
  'the fingerprint is not kept any longer than needed');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000815';
select is(public.get_my_suspension_reason(), 'Synthetic old reason',
  'the person can read why');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000805';
select results_eq(
  $$select user_id, display_name, reason from public.admin_get_suspended_citizens()$$,
  $$values (pg_temp.id(815), 'Synthetic 815', 'Synthetic old reason')$$,
  'an administrator finds the account, by the name of the Google sign-in');
select is((select count(*) from public.admin_get_audit_events(100)
  where action = 'citizen_suspended_again' and actor_id is null), 1::bigint,
  'and sees that it was suspended again');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000815';
select lives_ok('select public.delete_my_account()', 'leaving a second time');
reset role;
do $$ begin perform pg_temp.sign_up(816, 'google-811'); end; $$;
select is((select is_active from app_private.account_roles where user_id = pg_temp.id(816)),
  false, 'does not help');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000805';
select lives_ok($$select public.admin_reinstate_citizen(pg_temp.id(816), 'Synthetic reason')$$,
  'an administrator can reinstate the account');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000816';
do $$ begin perform public.delete_my_account(); end; $$;
reset role;
set local request.jwt.claim.sub = '';
do $$ begin perform pg_temp.sign_up(817, 'google-811'); end; $$;
select is((select is_active from app_private.account_roles where user_id = pg_temp.id(817)),
  true, 'after that nothing is remembered');

-- 6. Blocks ------------------------------------------------------------------
do $$
begin
  perform pg_temp.accept(812);
  perform pg_temp.request(909, 812, 807);
end;
$$;
insert into public.blocks (blocker_id, blocked_id, created_at)
values (pg_temp.id(807), pg_temp.id(812), '2026-01-02 03:04:05+00');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000812';
do $$ begin perform public.delete_my_account(); end; $$;
reset role;
do $$
begin
  perform pg_temp.sign_up(818, 'google-812');
  perform pg_temp.accept(818);
end;
$$;
select results_eq(
  $$select right(blocker_id::text, 3), right(blocked_id::text, 3), created_at
    from public.blocks$$,
  $$values ('807', '818', '2026-01-02 03:04:05+00'::timestamptz)$$,
  'a block is put back when a blocked person signs up again');
select is((select is_active from app_private.account_roles where user_id = pg_temp.id(818)),
  true, 'who is not suspended for it');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000818';
select throws_ok(
  $$select public.submit_consultation_request(pg_temp.id(807), 'consultation',
    'Synthetic request.', false, pg_temp.id(999), array[]::text[])$$,
  'PT403', null, 'and still cannot send a request');
do $$ begin perform public.delete_my_account(); end; $$;
reset role;
select is((select count(*) from app_private.kept_blocks), 1::bigint,
  'the block is kept once more');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000807';
do $$ begin perform public.delete_my_account(); end; $$;
reset role;
select is((select count(*) from app_private.kept_blocks), 0::bigint,
  'and goes when the person who blocked leaves');

-- 7. Two years ---------------------------------------------------------------
insert into app_private.kept_suspensions (fingerprint, reason, suspended_at, left_at)
values ('\x01', 'Old', now(), now() - interval '2 years 1 day'),
  ('\x02', 'Newer', now(), now() - interval '1 year 364 days');
insert into app_private.kept_blocks (fingerprint, blocker_id, blocked_at, left_at)
values ('\x01', pg_temp.id(801), now(), now() - interval '2 years 1 day'),
  ('\x02', pg_temp.id(801), now(), now() - interval '1 year 364 days');
select is((select command from cron.job
  where jobname = 'haqsathi-erase-old-fingerprints' and active),
  'select app_private.erase_old_fingerprints()', 'a task runs every day');
select lives_ok('select app_private.erase_old_fingerprints()', 'it works');
select results_eq(
  $$select fingerprint from app_private.kept_suspensions
    union all select fingerprint from app_private.kept_blocks$$,
  $$values ('\x02'::bytea), ('\x02'::bytea)$$,
  'fingerprints older than two years are erased, the others stay');

select * from finish();
rollback;
