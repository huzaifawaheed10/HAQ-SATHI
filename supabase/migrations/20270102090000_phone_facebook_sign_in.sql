-- People who come by phone or Facebook are recognised like those who come by
-- Google (owner decision of job 14).
--
-- When a suspended or blocked account is deleted, a fingerprint of every way in
-- which that person could sign in stays for two years: the account at Google,
-- the one at Facebook, or the phone number. A number counts only once a code
-- was typed, because anybody can ask for a code for any number. A new account
-- with one of them starts suspended and blocked, as it did for Google alone. A
-- fault in these steps still stops nobody.
--
-- Google fingerprints are made as before, so those that are kept still count.
-- The app from before this change notices no difference.
--
-- Tests: phone_facebook_sign_in_test.sql and account_gone_and_back_test.sql. To
-- take it out again: supabase/undo/phone_facebook_sign_in.sql.

-- What was kept of the same deleted account has the same value here.
alter table app_private.kept_suspensions
  add column departure uuid not null default pg_catalog.gen_random_uuid();
alter table app_private.kept_blocks
  add column departure uuid not null default pg_catalog.gen_random_uuid();

-- The argument is the provider, a colon, and what the provider calls the person.
create or replace function app_private.sign_in_fingerprint(p_provider_id text)
returns bytea
language sql
stable
security definer
set search_path = ''
as $$
  select extensions.hmac(convert_to(p_provider_id, 'UTF8'), secret.key, 'sha256')
  from app_private.fingerprint_key as secret;
$$;

-- Every way in which this person can sign in.
create function app_private.sign_in_fingerprints(p_user_id uuid)
returns setof bytea
language sql
stable
security definer
set search_path = ''
as $$
  select app_private.sign_in_fingerprint(sign_in.provider || ':' || sign_in.provider_id)
  from auth.identities as sign_in
  where sign_in.user_id = p_user_id and sign_in.provider in ('google', 'facebook')
  union
  select app_private.sign_in_fingerprint('phone:' || account.phone)
  from auth.users as account
  where account.id = p_user_id
    and account.phone <> '' and account.phone_confirmed_at is not null;
$$;

create or replace function app_private.keep_sign_in_fingerprints()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_departure uuid := pg_catalog.gen_random_uuid();
begin
  insert into app_private.kept_suspensions (fingerprint, reason, suspended_at, departure)
  select sign_in.fingerprint, suspension.reason, suspension.suspended_at, v_departure
  from app_private.citizen_suspensions as suspension
  cross join app_private.sign_in_fingerprints(old.id) as sign_in (fingerprint)
  where suspension.user_id = old.id
  on conflict (fingerprint) do update
  set reason = excluded.reason, suspended_at = excluded.suspended_at,
      left_at = excluded.left_at, departure = excluded.departure;

  insert into app_private.kept_blocks (fingerprint, blocker_id, blocked_at, departure)
  select sign_in.fingerprint, block_record.blocker_id, block_record.created_at, v_departure
  from public.blocks as block_record
  cross join app_private.sign_in_fingerprints(old.id) as sign_in (fingerprint)
  where block_record.blocked_id = old.id
  on conflict (fingerprint, blocker_id) do update
  set blocked_at = excluded.blocked_at, left_at = excluded.left_at,
      departure = excluded.departure;
  return old;
exception when others then
  -- Anyone can delete the account, also when this fails.
  raise warning 'No sign-in fingerprint was kept (%)', sqlstate;
  return old;
end;
$$;

-- No variable here has the type of a table: a missing table would then stop the
-- function before it can catch the fault.
create or replace function app_private.recognise_returning_sign_in()
returns trigger
language plpgsql
security definer
set search_path = ''
set lock_timeout = '2s'
as $$
declare
  v_user_id uuid;
  v_fingerprint bytea;
begin
  if tg_table_name = 'users' then
    v_user_id := new.id;
    v_fingerprint := app_private.sign_in_fingerprint('phone:' || new.phone);
  else
    v_user_id := new.user_id;
    v_fingerprint := app_private.sign_in_fingerprint(new.provider || ':' || new.provider_id);
  end if;

  update app_private.account_roles as account_role
  set is_active = false
  where account_role.user_id = v_user_id
    and account_role.role = 'citizen'
    and exists (
      select 1
      from app_private.kept_suspensions as kept
      where kept.fingerprint = v_fingerprint
    );
  if found then
    insert into app_private.citizen_suspensions (user_id, reason, suspended_at)
    select v_user_id, kept.reason, kept.suspended_at
    from app_private.kept_suspensions as kept
    where kept.fingerprint = v_fingerprint
    on conflict (user_id) do nothing;
    insert into app_private.audit_events (action, target_type, target_id, reason)
    select 'citizen_suspended_again', 'citizen', v_user_id::text, kept.reason
    from app_private.kept_suspensions as kept
    where kept.fingerprint = v_fingerprint;
    -- The other ways of the same person too: after a reinstatement they must
    -- not suspend the account once more.
    delete from app_private.kept_suspensions as kept
    where kept.departure in (
      select same.departure
      from app_private.kept_suspensions as same
      where same.fingerprint = v_fingerprint
    );
  end if;

  insert into public.blocks (blocker_id, blocked_id, created_at)
  select kept.blocker_id, v_user_id, kept.blocked_at
  from app_private.kept_blocks as kept
  where kept.fingerprint = v_fingerprint
    and kept.blocker_id <> v_user_id
  on conflict do nothing;
  delete from app_private.kept_blocks as kept
  where kept.departure in (
    select same.departure
    from app_private.kept_blocks as same
    where same.fingerprint = v_fingerprint
  );
  return null;
exception when others then
  -- Whatever goes wrong above, the sign-up goes on.
  raise warning 'A returning sign-in was not checked (%)', sqlstate;
  return null;
end;
$$;

-- Google has its trigger already.
create trigger on_auth_identity_created_haqsathi_facebook
  after insert on auth.identities
  for each row when (new.provider = 'facebook')
  execute function app_private.recognise_returning_sign_in();
-- The first right code for a number, and a number that takes the place of
-- another one.
create trigger on_auth_user_phone_confirmed_haqsathi
  after update of phone, phone_confirmed_at on auth.users
  for each row when (
    new.phone <> '' and new.phone_confirmed_at is not null
    and (old.phone_confirmed_at is null or old.phone is distinct from new.phone)
  )
  execute function app_private.recognise_returning_sign_in();

revoke all on function app_private.sign_in_fingerprints(uuid)
from public, anon, authenticated;
