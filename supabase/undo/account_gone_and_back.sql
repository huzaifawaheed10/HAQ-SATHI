-- Takes account_gone_and_back.sql out again. One statement: all of it, or
-- nothing. The key and the fingerprints are dropped, so a suspended person who
-- deleted the account can come back with a new one. Accepted requests to a
-- lawyer who deleted the account are cancelled, as they were before it.
--
-- Afterwards mark it as undone: supabase migration repair --status reverted
-- <version>
do $undo$
begin
perform cron.unschedule('haqsathi-erase-old-fingerprints');
drop trigger on_auth_identity_created_haqsathi on auth.identities;
drop trigger on_auth_user_deleted_haqsathi_fingerprint on auth.users;
drop trigger account_roles_tell_contacts on app_private.account_roles;
drop trigger lawyer_credentials_tell_contacts on app_private.lawyer_credentials;
drop function app_private.erase_old_fingerprints();
drop function app_private.recognise_returning_sign_in();
drop function app_private.keep_sign_in_fingerprints();
drop function app_private.sign_in_fingerprint(text);
drop function app_private.tell_contacts();
drop function public.get_my_unavailable_contacts();

-- As terms_reports_blocks.sql left it.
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
  select suspension.user_id, profile.display_name, suspension.reason, suspension.suspended_at
  from app_private.citizen_suspensions as suspension
  left join public.profiles as profile on profile.user_id = suspension.user_id
  order by suspension.suspended_at desc;
end;
$$;

-- As account_deletion.sql left it.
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
  insert into public.notifications (recipient_id, kind, related_id)
  select share.citizen_id, 'case_sharing_withdrawn', share.case_id
  from public.case_shares as share
  where share.lawyer_user_id = v_user_id and share.withdrawn_at is null;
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
    if v_request.status in ('sent', 'accepted') then
      update public.consultation_requests
      set status = 'cancelled',
          decided_at = now(),
          citizen_phone_share_withdrawn_at =
            case when citizen_shares_phone then now() else citizen_phone_share_withdrawn_at end,
          citizen_shares_phone = false,
          lawyer_phone_share_withdrawn_at =
            case when lawyer_shares_phone then now() else lawyer_phone_share_withdrawn_at end,
          lawyer_shares_phone = false
      where id = v_request.id;
      insert into public.notifications (recipient_id, kind, related_id)
      values (v_request.citizen_id, 'consultation_cancelled', v_request.id);
    end if;
    update public.consultation_requests set lawyer_id = v_gone
    where id = v_request.id;
  end loop;

  -- As a citizen: the lawyer's own case stays, without the link to this person.
  delete from public.case_shares where citizen_id = v_user_id;
  update app_private.cases
  set accepted_request_id = null, selected_citizen_id = null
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

-- As end_request_and_counts.sql left them.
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
      and not exists (
        select 1
        from app_private.cases as case_record
        where case_record.accepted_request_id = request_record.id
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
  insert into public.notifications (recipient_id, kind, related_id)
  values (
    case when v_actor_id = v_request.citizen_id
      then v_request.lawyer_id else v_request.citizen_id end,
    'consultation_cancelled', p_request_id
  );
  return now();
end;
$$;

drop function app_private.tell_open_contacts(uuid);
drop table app_private.kept_blocks;
drop table app_private.kept_suspensions;
drop table app_private.fingerprint_key;

update public.consultation_requests as request_record
set status = 'cancelled', decided_at = now()
where request_record.status = 'accepted'
  and not exists (
    select 1 from auth.users as account where account.id = request_record.lawyer_id
  );
alter table app_private.cases drop column client_left;

-- A value cannot be taken out of a type, so the type is made again.
delete from public.notifications where kind = 'contact_unavailable';
alter type public.notification_kind rename to notification_kind_before;
create type public.notification_kind as enum (
  'lawyer_application_decided',
  'consultation_received',
  'consultation_decided',
  'consultation_cancelled',
  'case_shared',
  'case_sharing_withdrawn',
  'case_stage_changed',
  'case_update_shared'
);
revoke all on type public.notification_kind from public, anon, authenticated;
grant usage on type public.notification_kind to authenticated;
alter table public.notifications
  alter column kind type public.notification_kind using kind::text::public.notification_kind;
drop type public.notification_kind_before;
end;
$undo$;
