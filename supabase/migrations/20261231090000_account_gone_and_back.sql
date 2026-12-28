-- When somebody is gone, and when they come back (owner decisions of job 12).
--
-- 1. An accepted request stays when one of the two accounts is suspended or
--    deleted, so that a wrong suspension can be undone. The other person gets
--    one notice, and the app can ask which requests and cases it is about.
--    Neither says why.
-- 2. When a suspended or blocked account is deleted, a fingerprint of its
--    Google sign-in stays for two years. A new account with the same sign-in
--    starts suspended, with the old reason, and the blocks are put back. A
--    fault in this step never stops a sign-up.
--
-- Tests: account_gone_and_back_test.sql and account_deletion_test.sql. To take
-- it out again: supabase/undo/account_gone_and_back.sql.

-- 1. The other person ---------------------------------------------------------

alter type public.notification_kind add value 'contact_unavailable';

-- The client of this case deleted the account.
alter table app_private.cases add column client_left boolean not null default false;

-- One notice for each person who has an open accepted request with this
-- account. It names no request: those of a citizen are erased with the account.
create function app_private.tell_open_contacts(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- The same order of locks as in the other changes to requests.
  perform 1
  from public.consultation_requests as request_record
  where p_user_id in (request_record.citizen_id, request_record.lawyer_id)
  order by request_record.id
  for update;

  insert into public.notifications (recipient_id, kind)
  select distinct account.id, 'contact_unavailable'::public.notification_kind
  from public.consultation_requests as request_record
  join auth.users as account
    on account.id = case when request_record.citizen_id = p_user_id
      then request_record.lawyer_id else request_record.citizen_id end
  where p_user_id in (request_record.citizen_id, request_record.lawyer_id)
    and app_private.accepted_request_is_open(request_record.id);
end;
$$;

-- The argument is the column that names the account.
create function app_private.tell_contacts()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform app_private.tell_open_contacts((to_jsonb(new) ->> tg_argv[0])::uuid);
  return null;
end;
$$;

create trigger lawyer_credentials_tell_contacts
  after update of status on app_private.lawyer_credentials
  for each row when (old.status = 'verified' and new.status = 'suspended')
  execute function app_private.tell_contacts('lawyer_user_id');
create trigger account_roles_tell_contacts
  after update of is_active on app_private.account_roles
  for each row when (old.is_active and not new.is_active)
  execute function app_private.tell_contacts('user_id');

-- Whether the caller can end this request. A request with a case ends with its
-- case, unless the lawyer is not there to close it.
create or replace function public.can_end_consultation_request(p_request_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.consultation_requests as request_record
    where request_record.id = p_request_id
      and (select auth.uid()) in (request_record.citizen_id, request_record.lawyer_id)
      and request_record.status = 'accepted'
      and (
        not exists (
          select 1
          from app_private.cases as case_record
          where case_record.accepted_request_id = request_record.id
        )
        or (
          request_record.citizen_id = (select auth.uid())
          and not app_private.is_active_contact_account(request_record.lawyer_id)
        )
      )
  );
$$;

create or replace function public.end_consultation_request(p_request_id uuid)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_request public.consultation_requests%rowtype;
begin
  if v_actor_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;

  -- create_case locks the same row, so a case that is being made is waited
  -- for and then seen below.
  select request_record.* into v_request
  from public.consultation_requests as request_record
  where request_record.id = p_request_id
    and v_actor_id in (request_record.citizen_id, request_record.lawyer_id)
  for update;
  if not found then
    raise exception using errcode = '42501', message = 'Consultation request is unavailable';
  end if;
  if not public.can_end_consultation_request(p_request_id) then
    raise exception using errcode = '55000', message = 'Only an accepted request without a case can be ended';
  end if;

  update public.consultation_requests
  set status = 'cancelled',
      decided_at = now(),
      citizen_phone_share_withdrawn_at =
        case when citizen_shares_phone then now() else citizen_phone_share_withdrawn_at end,
      citizen_shares_phone = false,
      lawyer_phone_share_withdrawn_at =
        case when lawyer_shares_phone then now() else lawyer_phone_share_withdrawn_at end,
      lawyer_shares_phone = false
  where id = p_request_id;
  -- An account that was deleted gets no notice.
  insert into public.notifications (recipient_id, kind, related_id)
  select account.id, 'consultation_cancelled', p_request_id
  from auth.users as account
  where account.id = case when v_actor_id = v_request.citizen_id
    then v_request.lawyer_id else v_request.citizen_id end;
  return now();
end;
$$;

-- The caller's accepted requests and cases whose other person has no active
-- account now.
create function public.get_my_unavailable_contacts()
returns table (request_id uuid, case_id uuid, can_end boolean)
language sql
stable
security definer
set search_path = ''
as $$
  with caller as (
    select (select auth.uid()) as id
    where app_private.has_active_contact_account()
      and app_private.has_current_consent()
  )
  select request_record.id, null::uuid,
    public.can_end_consultation_request(request_record.id)
  from public.consultation_requests as request_record
  join caller on caller.id in (request_record.citizen_id, request_record.lawyer_id)
  where request_record.status = 'accepted'
    and not app_private.is_active_contact_account(
      case when request_record.citizen_id = caller.id
        then request_record.lawyer_id else request_record.citizen_id end
    )
  union all
  -- What a lawyer shared with the caller.
  select null, share.case_id, exists (
    select 1
    from public.consultation_requests as request_record
    where request_record.citizen_id = share.citizen_id
      and request_record.lawyer_id = share.lawyer_user_id
      and request_record.status = 'accepted'
  )
  from public.case_shares as share
  join caller on caller.id = share.citizen_id
  where not app_private.is_active_contact_account(share.lawyer_user_id)
  union all
  -- The caller's own cases as a lawyer.
  select null, case_record.id, false
  from app_private.cases as case_record
  join caller on caller.id = case_record.lawyer_id
  where case_record.client_left
    or (case_record.selected_citizen_id is not null
      and not app_private.is_active_contact_account(case_record.selected_citizen_id));
$$;

create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_gone uuid := pg_catalog.gen_random_uuid();
  v_credentials app_private.lawyer_credentials%rowtype;
  v_role app_private.account_role;
  v_request record;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;

  -- The same order of locks as in suspension and the lawyer's work.
  select credentials.* into v_credentials
  from app_private.lawyer_credentials as credentials
  where credentials.lawyer_user_id = v_user_id
  for update;
  select account_role.role into v_role
  from app_private.account_roles as account_role
  where account_role.user_id = v_user_id
  for update;
  if not found then
    raise exception using errcode = '42501', message = 'Account is unavailable';
  end if;

  if v_role = 'admin' then
    -- Two administrators leaving at the same moment wait for each other here.
    perform pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended('haqsathi.delete_admin', 0)
    );
    if not exists (
      select 1
      from app_private.account_roles as other
      where other.role = 'admin' and other.is_active and other.user_id <> v_user_id
    ) then
      raise exception using errcode = '55000',
        message = 'The only administrator cannot delete the account';
    end if;
  end if;

  -- After a suspension the others know already.
  if app_private.is_active_contact_account(v_user_id) then
    perform app_private.tell_open_contacts(v_user_id);
  end if;

  perform app_private.purge_departed_records();
  insert into app_private.departed_accounts (id) values (v_gone);
  if v_credentials.status = 'suspended' then
    insert into app_private.departed_suspensions (
      id, bar_council, submitted_license, reason, suspended_at
    ) values (
      v_gone, v_credentials.bar_council, v_credentials.submitted_license,
      v_credentials.suspension_reason, v_credentials.reviewed_at
    );
  end if;

  -- As a lawyer: clients keep what was shared with them, and nothing else stays.
  update public.case_shares
  set lawyer_user_id = v_gone, withdrawn_at = coalesce(withdrawn_at, now())
  where lawyer_user_id = v_user_id;
  delete from public.case_updates
  where lawyer_user_id = v_user_id and not visible_to_client;
  update public.case_updates set lawyer_user_id = v_gone
  where lawyer_user_id = v_user_id;
  delete from app_private.case_private
  where case_id in (select id from app_private.cases where lawyer_id = v_user_id);
  delete from app_private.cases where lawyer_id = v_user_id;

  for v_request in
    select request_record.id, request_record.citizen_id, request_record.status
    from public.consultation_requests as request_record
    where request_record.lawyer_id = v_user_id
    order by request_record.id
    for update
  loop
    -- An accepted request stays accepted, as after a suspension, and no number
    -- stays shared on it.
    update public.consultation_requests
    set lawyer_id = v_gone,
        citizen_phone_share_withdrawn_at =
          case when citizen_shares_phone then now() else citizen_phone_share_withdrawn_at end,
        citizen_shares_phone = false,
        lawyer_phone_share_withdrawn_at =
          case when lawyer_shares_phone then now() else lawyer_phone_share_withdrawn_at end,
        lawyer_shares_phone = false
    where id = v_request.id;
    if v_request.status = 'sent' then
      update public.consultation_requests
      set status = 'cancelled', decided_at = now()
      where id = v_request.id;
      insert into public.notifications (recipient_id, kind, related_id)
      values (v_request.citizen_id, 'consultation_cancelled', v_request.id);
    end if;
  end loop;

  -- As a citizen: the lawyer's own case stays, without the link to this person,
  -- and says that the client left.
  delete from public.case_shares where citizen_id = v_user_id;
  update app_private.cases
  set accepted_request_id = null, selected_citizen_id = null, client_left = true
  where selected_citizen_id = v_user_id;
  delete from public.notifications
  where related_id in (
    select id from public.consultation_requests where citizen_id = v_user_id
  );
  delete from public.request_articles
  where request_id in (
    select id from public.consultation_requests where citizen_id = v_user_id
  );
  delete from public.consultation_requests where citizen_id = v_user_id;

  -- What stays for two years, without the person.
  update public.reports set reporter_id = v_gone where reporter_id = v_user_id;
  update public.reports set lawyer_id = v_gone where lawyer_id = v_user_id;
  update public.reports set reviewed_by = v_gone where reviewed_by = v_user_id;
  update app_private.audit_events set actor_id = v_gone where actor_id = v_user_id;
  update app_private.audit_events set target_id = v_gone::text
  where target_type = 'lawyer' and target_id = v_user_id::text;
  update app_private.lawyer_credentials set reviewed_by = v_gone
  where reviewed_by = v_user_id;

  delete from public.lawyer_public_profiles where user_id = v_user_id;
  delete from app_private.lawyer_credentials where lawyer_user_id = v_user_id;
  delete from public.notifications where recipient_id = v_user_id;
  delete from public.question_history where citizen_id = v_user_id;
  delete from public.consent_acceptances where user_id = v_user_id;
  delete from app_private.user_contacts where user_id = v_user_id;
  delete from app_private.account_roles where user_id = v_user_id;
  delete from public.profiles where user_id = v_user_id;
  delete from auth.users where id = v_user_id;
end;
$$;

-- 2. The same Google sign-in --------------------------------------------------

-- Made here, so every database has its own key and nobody has written it down.
create table app_private.fingerprint_key (
  only_one boolean primary key default true check (only_one),
  key bytea not null check (octet_length(key) = 32)
);
insert into app_private.fingerprint_key (key) values (extensions.gen_random_bytes(32));

create table app_private.kept_suspensions (
  fingerprint bytea primary key,
  reason text not null,
  suspended_at timestamptz not null,
  left_at timestamptz not null default now()
);
create table app_private.kept_blocks (
  fingerprint bytea not null,
  blocker_id uuid not null references auth.users (id) on delete cascade,
  blocked_at timestamptz not null,
  left_at timestamptz not null default now(),
  primary key (fingerprint, blocker_id)
);
create index kept_blocks_blocker_idx on app_private.kept_blocks (blocker_id);

alter table app_private.fingerprint_key enable row level security;
alter table app_private.kept_suspensions enable row level security;
alter table app_private.kept_blocks enable row level security;
revoke all on table
  app_private.fingerprint_key, app_private.kept_suspensions, app_private.kept_blocks
from public, anon, authenticated;

-- Made from the id that Google gives the person, not from the email address.
create function app_private.sign_in_fingerprint(p_provider_id text)
returns bytea
language sql
stable
security definer
set search_path = ''
as $$
  select extensions.hmac(convert_to('google:' || p_provider_id, 'UTF8'), secret.key, 'sha256')
  from app_private.fingerprint_key as secret;
$$;

create function app_private.keep_sign_in_fingerprints()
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

-- No variable here has the type of a table: a missing table would then stop the
-- function before it can catch the fault.
create function app_private.recognise_returning_sign_in()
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

create trigger on_auth_user_deleted_haqsathi_fingerprint
  before delete on auth.users
  for each row execute function app_private.keep_sign_in_fingerprints();
create trigger on_auth_identity_created_haqsathi
  after insert on auth.identities
  for each row when (new.provider = 'google')
  execute function app_private.recognise_returning_sign_in();

create or replace function public.admin_get_suspended_citizens()
returns table (user_id uuid, display_name text, reason text, suspended_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not (app_private.has_active_role('admin') and app_private.has_current_consent()) then
    raise exception using errcode = '42501', message = 'Administrator required';
  end if;
  return query
  -- Somebody who came back has no name in the app yet, only the one of the
  -- Google sign-in.
  select suspension.user_id,
    coalesce(profile.display_name, account.raw_user_meta_data ->> 'full_name'),
    suspension.reason, suspension.suspended_at
  from app_private.citizen_suspensions as suspension
  join auth.users as account on account.id = suspension.user_id
  left join public.profiles as profile on profile.user_id = suspension.user_id
  order by suspension.suspended_at desc;
end;
$$;

-- 3. Two years ----------------------------------------------------------------

-- Apart from the other old records: those are also cleared whenever somebody
-- deletes an account, and a fault here must not stop that.
create function app_private.erase_old_fingerprints()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from app_private.kept_suspensions where left_at < now() - interval '2 years';
  delete from app_private.kept_blocks where left_at < now() - interval '2 years';
$$;

-- 02:22 in Pakistan.
select cron.schedule(
  'haqsathi-erase-old-fingerprints',
  '22 21 * * *',
  'select app_private.erase_old_fingerprints()'
);

-- Grants ----------------------------------------------------------------------

revoke all on function
  app_private.tell_open_contacts(uuid),
  app_private.tell_contacts(),
  app_private.sign_in_fingerprint(text),
  app_private.keep_sign_in_fingerprints(),
  app_private.recognise_returning_sign_in(),
  app_private.erase_old_fingerprints()
from public, anon, authenticated;
revoke all on function public.get_my_unavailable_contacts() from public, anon;
grant execute on function public.get_my_unavailable_contacts() to authenticated;
