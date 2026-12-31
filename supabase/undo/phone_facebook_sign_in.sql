-- Takes phone_facebook_sign_in.sql out again. One statement: all of it, or
-- nothing. Then only a Google sign-in is recognised again. What was kept of a
-- phone number or of Facebook means nothing any more and is erased after two
-- years, like the rest.
--
-- Afterwards mark it as undone: supabase migration repair --status reverted
-- <version>
do $undo$
begin
drop trigger on_auth_user_phone_confirmed_haqsathi on auth.users;
drop trigger on_auth_identity_created_haqsathi_facebook on auth.identities;

-- As account_gone_and_back.sql left them.
create or replace function app_private.sign_in_fingerprint(p_provider_id text)
returns bytea
language sql
stable
security definer
set search_path = ''
as $$
  select extensions.hmac(convert_to('google:' || p_provider_id, 'UTF8'), secret.key, 'sha256')
  from app_private.fingerprint_key as secret;
$$;

create or replace function app_private.keep_sign_in_fingerprints()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into app_private.kept_suspensions (fingerprint, reason, suspended_at)
  select app_private.sign_in_fingerprint(sign_in.provider_id), suspension.reason,
    suspension.suspended_at
  from app_private.citizen_suspensions as suspension
  join auth.identities as sign_in on sign_in.user_id = suspension.user_id
  where suspension.user_id = old.id and sign_in.provider = 'google'
  on conflict (fingerprint) do update
  set reason = excluded.reason, suspended_at = excluded.suspended_at,
      left_at = excluded.left_at;

  insert into app_private.kept_blocks (fingerprint, blocker_id, blocked_at)
  select app_private.sign_in_fingerprint(sign_in.provider_id), block_record.blocker_id,
    block_record.created_at
  from public.blocks as block_record
  join auth.identities as sign_in on sign_in.user_id = block_record.blocked_id
  where block_record.blocked_id = old.id and sign_in.provider = 'google'
  on conflict (fingerprint, blocker_id) do update
  set blocked_at = excluded.blocked_at, left_at = excluded.left_at;
  return old;
exception when others then
  -- Anyone can delete the account, also when this fails.
  raise warning 'No sign-in fingerprint was kept (%)', sqlstate;
  return old;
end;
$$;

create or replace function app_private.recognise_returning_sign_in()
returns trigger
language plpgsql
security definer
set search_path = ''
set lock_timeout = '2s'
as $$
declare
  v_fingerprint bytea;
begin
  v_fingerprint := app_private.sign_in_fingerprint(new.provider_id);

  update app_private.account_roles as account_role
  set is_active = false
  where account_role.user_id = new.user_id
    and account_role.role = 'citizen'
    and exists (
      select 1
      from app_private.kept_suspensions as kept
      where kept.fingerprint = v_fingerprint
    );
  if found then
    insert into app_private.citizen_suspensions (user_id, reason, suspended_at)
    select new.user_id, kept.reason, kept.suspended_at
    from app_private.kept_suspensions as kept
    where kept.fingerprint = v_fingerprint
    on conflict (user_id) do nothing;
    insert into app_private.audit_events (action, target_type, target_id, reason)
    select 'citizen_suspended_again', 'citizen', new.user_id::text, kept.reason
    from app_private.kept_suspensions as kept
    where kept.fingerprint = v_fingerprint;
    delete from app_private.kept_suspensions as kept
    where kept.fingerprint = v_fingerprint;
  end if;

  insert into public.blocks (blocker_id, blocked_id, created_at)
  select kept.blocker_id, new.user_id, kept.blocked_at
  from app_private.kept_blocks as kept
  where kept.fingerprint = v_fingerprint
    and kept.blocker_id <> new.user_id
  on conflict do nothing;
  delete from app_private.kept_blocks as kept
  where kept.fingerprint = v_fingerprint;
  return null;
exception when others then
  -- Whatever goes wrong above, the sign-up goes on.
  raise warning 'A returning sign-in was not checked (%)', sqlstate;
  return null;
end;
$$;

drop function app_private.sign_in_fingerprints(uuid);
alter table app_private.kept_blocks drop column departure;
alter table app_private.kept_suspensions drop column departure;
end;
$undo$;
