-- Needs a database without any data, with all migrations applied. Never run it
-- on a hosted project. All rows are synthetic and rolled back at the end.
begin;
create extension if not exists pgtap with schema extensions;
select plan(44);

-- 701 a lawyer, 705 an administrator. From 711 on: people who sign up.
create function pg_temp.id(n integer)
returns uuid
language sql
immutable
as $$ select ('00000000-0000-0000-0000-000000000' || n)::uuid $$;

create function pg_temp.sign_up(n integer, p_name text default null)
returns void
language sql
as $$
  insert into auth.users (
    id, instance_id, aud, role, encrypted_password, raw_app_meta_data,
    raw_user_meta_data, created_at, updated_at
  ) values (
    pg_temp.id(n), '00000000-0000-0000-0000-000000000000', 'authenticated',
    'authenticated', '', '{}',
    case when p_name is null then '{}' else jsonb_build_object('full_name', p_name) end,
    now(), now()
  );
$$;
-- As the sign-in service adds the account of a person at Google or Facebook.
create function pg_temp.sign_in_with(n integer, p_provider text, p_provider_id text)
returns void
language sql
as $$
  insert into auth.identities (
    provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at
  ) values (
    p_provider_id, pg_temp.id(n), jsonb_build_object('sub', p_provider_id), p_provider,
    now(), now(), now()
  );
$$;
-- As it does it for a phone number: somebody asks for a code, and the number
-- counts as confirmed only once the code was typed.
create function pg_temp.ask_for_code(n integer, p_number text)
returns void
language sql
as $$
  select pg_temp.sign_up(n);
  update auth.users set phone = p_number where id = pg_temp.id(n);
  select pg_temp.sign_in_with(n, 'phone', pg_temp.id(n)::text);
$$;
create function pg_temp.type_code(n integer)
returns void
language sql
as $$
  update auth.users set phone_confirmed_at = now(), confirmation_token = ''
  where id = pg_temp.id(n);
$$;
create function pg_temp.come_with(
  n integer, p_provider text, p_provider_id text, p_name text default null
)
returns void
language sql
as $$
  select pg_temp.sign_up(n, p_name);
  select pg_temp.sign_in_with(n, p_provider, p_provider_id);
$$;
create function pg_temp.suspend(n integer)
returns void
language sql
as $$
  insert into app_private.citizen_suspensions (user_id, reason, suspended_at)
  values (pg_temp.id(n), 'Synthetic reason ' || n, '2026-01-02 03:04:05+00');
  update app_private.account_roles set is_active = false where user_id = pg_temp.id(n);
$$;
create function pg_temp.leave(n integer)
returns void
language plpgsql
as $$
begin
  perform set_config('request.jwt.claim.sub', pg_temp.id(n)::text, true);
  set local role authenticated;
  perform public.delete_my_account();
  reset role;
  perform set_config('request.jwt.claim.sub', '', true);
end;
$$;
-- "active", or the reason of the suspension.
create function pg_temp.state(n integer)
returns text
language sql
as $$
  select case when account.is_active then 'active' else suspension.reason end
  from app_private.account_roles as account
  left join app_private.citizen_suspensions as suspension using (user_id)
  where account.user_id = pg_temp.id(n);
$$;

do $$
begin
  perform pg_temp.sign_up(701);
  perform pg_temp.sign_up(705);
end;
$$;
insert into public.consent_acceptances (user_id, consent_version)
select pg_temp.id(n), app_private.current_consent_version() from unnest(array[701, 705]) as n;
insert into public.terms_acceptances (user_id, terms_version)
select pg_temp.id(n), app_private.current_terms_version() from unnest(array[701, 705]) as n;
update app_private.account_roles set role = 'admin' where user_id = pg_temp.id(705);
update app_private.account_roles set role = 'lawyer' where user_id = pg_temp.id(701);
insert into app_private.lawyer_credentials (
  lawyer_user_id, submitted_license, bar_council, verified_license, status,
  reviewed_by, reviewed_at
) values (
  pg_temp.id(701), 'SYNTHETIC-701', 'Synthetic Bar Council', 'SYNTHETIC-701', 'verified',
  pg_temp.id(705), now()
);
insert into public.lawyer_public_profiles (user_id, display_name, city, available, is_listed)
values (pg_temp.id(701), 'Synthetic lawyer', 'Synthetic City', true, true);

select ok(not has_function_privilege('authenticated',
  'app_private.sign_in_fingerprints(uuid)', 'execute'), 'the app cannot ask for a fingerprint');
select ok(not has_function_privilege('anon',
  'app_private.sign_in_fingerprints(uuid)', 'execute'), 'nor can a guest');

-- 1. Someone who comes with a phone number can do what everybody can ---------
do $$
begin
  perform pg_temp.ask_for_code(711, '920000000711');
  perform pg_temp.type_code(711);
end;
$$;
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000711';
select results_eq(
  $$select account_role_text, is_active, has_current_consent
    from public.get_my_account_status()$$,
  $$values ('citizen', true, false)$$, 'a new number is a citizen who has to accept the text');
select lives_ok(
  $$select public.record_consent_acceptance(
    (select required_consent_version from public.get_my_account_status()))$$,
  'the text is accepted');
select lives_ok($$select public.record_terms_acceptance('terms-v1')$$, 'and the terms');
update public.profiles set display_name = 'Synthetic phone', city = 'Synthetic City'
where user_id = pg_temp.id(711);
select is((select display_name from public.profiles where user_id = pg_temp.id(711)),
  'Synthetic phone', 'the name is saved');
select is((select contacts.phone from public.get_my_contacts() as contacts), null,
  'the number of the sign-in is not put into the profile');
select lives_ok(
  $$select public.submit_consultation_request(pg_temp.id(701), 'consultation',
    'Synthetic request.', false, pg_temp.id(799), array[]::text[])$$,
  'a request can be sent');
reset role;
set local request.jwt.claim.sub = '';

-- 2. A suspended number ------------------------------------------------------
do $$
begin
  perform pg_temp.suspend(711);
  perform pg_temp.leave(711);
end;
$$;
select is((select count(*) from auth.users where id = pg_temp.id(711)), 0::bigint,
  'a suspended person can delete the account');
select results_eq(
  $$select reason, suspended_at, left_at, octet_length(fingerprint)
    from app_private.kept_suspensions$$,
  $$values ('Synthetic reason 711', '2026-01-02 03:04:05+00'::timestamptz, now(), 32)$$,
  'the reason stays, with one fingerprint');
select ok((select fingerprint not in (
    sha256('920000000711'), sha256('phone:920000000711'), sha256('+920000000711')
  ) and kept::text !~ '920000000711'
  from app_private.kept_suspensions as kept),
  'which cannot be made without the key, and does not hold the number');

select lives_ok($$select pg_temp.ask_for_code(712, '920000000711')$$,
  'somebody asks for a code for this number');
select is(pg_temp.state(712), 'active', 'which alone says nothing about who it is');
select is((select count(*) from app_private.kept_suspensions), 1::bigint,
  'so the fingerprint is still kept');
select lives_ok('select pg_temp.type_code(712)', 'the right code is not refused');
select is(pg_temp.state(712), 'Synthetic reason 711',
  'and now the account is suspended as the old one was');
select is((select count(*) from app_private.kept_suspensions), 0::bigint,
  'the fingerprint is not kept any longer than needed');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000712';
select is(public.get_my_suspension_reason(), 'Synthetic reason 711', 'the person can read why');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000705';
select results_eq(
  $$select user_id, display_name, reason from public.admin_get_suspended_citizens()$$,
  $$values (pg_temp.id(712), null, 'Synthetic reason 711')$$,
  'an administrator finds the account, without a name and without the number');
select lives_ok($$select public.admin_reinstate_citizen(pg_temp.id(712), 'Synthetic reason')$$,
  'and can reinstate it');
reset role;
set local request.jwt.claim.sub = '';
do $$ begin perform pg_temp.type_code(712); end; $$;
select is(pg_temp.state(712), 'active', 'the next sign-in with a code does not change that');
do $$
begin
  perform pg_temp.ask_for_code(713, '920000000713');
  perform pg_temp.type_code(713);
end;
$$;
select is(pg_temp.state(713), 'active', 'another number is not suspended');

-- A number that was never confirmed is not a sign-in: it may be anybody's.
do $$
begin
  perform pg_temp.ask_for_code(714, '920000000714');
  perform pg_temp.suspend(714);
  perform pg_temp.leave(714);
end;
$$;
select is((select count(*) from app_private.kept_suspensions), 0::bigint,
  'a number without a right code leaves no fingerprint');

-- An account that gets another number.
do $$
begin
  perform pg_temp.suspend(713);
  perform pg_temp.leave(713);
  update auth.users set phone = '920000000713' where id = pg_temp.id(712);
end;
$$;
select is(pg_temp.state(712), 'Synthetic reason 713',
  'the number of a suspended person counts in an older account too');

-- 3. Facebook ----------------------------------------------------------------
do $$
begin
  perform pg_temp.come_with(721, 'facebook', '7000000001', 'Synthetic Facebook');
  perform pg_temp.suspend(721);
  perform pg_temp.leave(721);
  perform pg_temp.come_with(722, 'google', '7000000001');
end;
$$;
select is(pg_temp.state(722), 'active', 'the same digits at Google are another person');
select lives_ok(
  $$select pg_temp.come_with(723, 'facebook', '7000000001', 'Synthetic Facebook')$$,
  'the person comes back with Facebook and is not refused');
select is(pg_temp.state(723), 'Synthetic reason 721', 'and is suspended as before');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000705';
select is(
  (select display_name from public.admin_get_suspended_citizens()
    where user_id = pg_temp.id(723)),
  'Synthetic Facebook', 'an administrator sees the name from Facebook');
select is((select count(*) from public.admin_get_audit_events(100)
  where action = 'citizen_suspended_again' and target_id = pg_temp.id(723)::text), 1::bigint,
  'and that it was suspended again');
reset role;
set local request.jwt.claim.sub = '';

-- 4. Google as before --------------------------------------------------------
do $$
begin
  perform pg_temp.suspend(722);
  perform pg_temp.leave(722);
end;
$$;
select is(
  (select fingerprint from app_private.kept_suspensions),
  (select extensions.hmac(convert_to('google:7000000001', 'UTF8'), key, 'sha256')
    from app_private.fingerprint_key),
  'a Google fingerprint is made as before, so those from earlier still count');
-- One from before this change.
insert into app_private.kept_suspensions (fingerprint, reason, suspended_at)
select extensions.hmac(convert_to('google:7000000002', 'UTF8'), key, 'sha256'),
  'Synthetic old reason', now()
from app_private.fingerprint_key;
do $$
begin
  perform pg_temp.come_with(724, 'google', '7000000002');
end;
$$;
select is(pg_temp.state(724), 'Synthetic old reason', 'one of them is recognised');
select is((select count(*) from app_private.kept_suspensions), 1::bigint,
  'and only that one is erased');
delete from app_private.kept_suspensions;

-- 5. One person with two ways to sign in -------------------------------------
do $$
begin
  perform pg_temp.come_with(731, 'google', 'g-731');
  perform pg_temp.sign_in_with(731, 'facebook', 'f-731');
  insert into public.blocks (blocker_id, blocked_id, created_at)
  values (pg_temp.id(701), pg_temp.id(731), '2026-01-02 03:04:05+00');
  perform pg_temp.suspend(731);
  perform pg_temp.leave(731);
end;
$$;
select is((select count(*) from app_private.kept_suspensions), 2::bigint,
  'both ways are kept');
select is((select count(*) from app_private.kept_blocks), 2::bigint, 'also for a block');
do $$
begin
  perform pg_temp.come_with(732, 'google', 'g-731');
end;
$$;
select is(pg_temp.state(732), 'Synthetic reason 731', 'one of them is enough');
select results_eq(
  $$select blocker_id, blocked_id, created_at from public.blocks$$,
  $$values (pg_temp.id(701), pg_temp.id(732), '2026-01-02 03:04:05+00'::timestamptz)$$,
  'the block is put back');
select is(
  (select count(*) from app_private.kept_suspensions)
    + (select count(*) from app_private.kept_blocks), 0::bigint,
  'and nothing of that account is kept any longer');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000705';
select lives_ok($$select public.admin_reinstate_citizen(pg_temp.id(732), 'Synthetic reason')$$,
  'an administrator reinstates the person');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000701';
select lives_ok($$select public.unblock_person(pg_temp.id(732))$$, 'the lawyer ends the block');
reset role;
set local request.jwt.claim.sub = '';
do $$ begin perform pg_temp.sign_in_with(732, 'facebook', 'f-731'); end; $$;
select is(pg_temp.state(732), 'active', 'the other way does not suspend again');
select is((select count(*) from public.blocks), 0::bigint, 'and does not block again');

-- 6. A fault stops nobody ----------------------------------------------------
do $$ begin perform pg_temp.ask_for_code(741, '920000000741'); end; $$;
alter table app_private.kept_suspensions rename to kept_suspensions_away;
select lives_ok('select pg_temp.type_code(741)',
  'a number can be confirmed while a table is missing');
select lives_ok($$select pg_temp.come_with(742, 'facebook', 'f-742')$$,
  'and somebody can come with Facebook');
select lives_ok('select pg_temp.leave(741)', 'and leave');
alter table app_private.kept_suspensions_away rename to kept_suspensions;

select * from finish();
rollback;
