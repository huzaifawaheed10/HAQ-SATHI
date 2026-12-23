-- DRAFT, not applied to any database. It is not a migration: `supabase db push`
-- reads supabase/migrations only. To use it, review it, copy it into a new
-- migration and run phone_sharing_test.sql on a local database.
--
-- Phone sharing on one accepted request (FR-18). Sharing is off until a
-- participant switches it on for their own number, and only after the lawyer
-- has accepted. Switching it off stays with withdraw_my_phone_sharing, and who
-- may see a number stays with get_accepted_contact; both exist already.
--
-- Nothing here writes a number to the audit trail, to a notification or into
-- an error message.
--
-- It changes one earlier rule: a request can no longer be sent with
-- p_citizen_shares_phone = true. The app always sends false. In
-- supabase/tests/core_rls_workflows_test.sql the first synthetic request sends
-- true, so that test has to share the number after acceptance instead.

-- Take back any number that was shared before acceptance, then forbid it.
update public.consultation_requests
set citizen_phone_share_withdrawn_at =
      case when citizen_shares_phone then now() else citizen_phone_share_withdrawn_at end,
    citizen_shares_phone = false,
    lawyer_phone_share_withdrawn_at =
      case when lawyer_shares_phone then now() else lawyer_phone_share_withdrawn_at end,
    lawyer_shares_phone = false
where status <> 'accepted'
  and (citizen_shares_phone or lawyer_shares_phone);

-- A later way to end an accepted request by its status has to switch both off
-- in the same statement, or this constraint refuses it.
alter table public.consultation_requests
  add constraint consultation_requests_phone_share_accepted check (
    status = 'accepted' or (not citizen_shares_phone and not lawyer_shares_phone)
  );

-- An accepted request ends when every case made from it is closed. Without a
-- case it stays open: it has no end of its own yet.
create or replace function app_private.accepted_request_is_open(p_request_id uuid)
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
      and request_record.status = 'accepted'
  ) and (
    not exists (
      select 1
      from app_private.cases as case_record
      where case_record.accepted_request_id = p_request_id
    )
    or exists (
      select 1
      from app_private.cases as case_record
      where case_record.accepted_request_id = p_request_id
        and case_record.stage <> 'closed'
    )
  );
$$;

create or replace function app_private.stop_phone_sharing_with_case()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Wait for a participant who is switching sharing on right now, so that the
  -- update below sees that change and undoes it.
  perform 1
  from public.consultation_requests as request_record
  where request_record.id = new.accepted_request_id
  for update;

  if not app_private.accepted_request_is_open(new.accepted_request_id) then
    update public.consultation_requests
    set citizen_phone_share_withdrawn_at =
          case when citizen_shares_phone then now() else citizen_phone_share_withdrawn_at end,
        citizen_shares_phone = false,
        lawyer_phone_share_withdrawn_at =
          case when lawyer_shares_phone then now() else lawyer_phone_share_withdrawn_at end,
        lawyer_shares_phone = false
    where id = new.accepted_request_id
      and (citizen_shares_phone or lawyer_shares_phone);
  end if;
  return null;
end;
$$;

create trigger cases_stop_phone_sharing
  after update of stage on app_private.cases
  for each row
  when (new.stage = 'closed' and new.accepted_request_id is not null)
  execute function app_private.stop_phone_sharing_with_case();

-- What the caller may see of phone sharing on one of their own requests.
create or replace function public.get_my_phone_sharing(p_request_id uuid)
returns table (
  -- The request is accepted and has not ended.
  can_share boolean,
  -- The caller has saved a number that could be shared.
  has_phone boolean,
  -- The caller shares their own number on this request.
  shares_phone boolean,
  -- The other person's number, only while that person shares it.
  other_phone text
)
language plpgsql
stable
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
  if not app_private.is_active_contact_account(v_actor_id)
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active account with current consent required';
  end if;

  select request_record.* into v_request
  from public.consultation_requests as request_record
  where request_record.id = p_request_id
    and v_actor_id in (request_record.citizen_id, request_record.lawyer_id);
  if not found then
    raise exception using errcode = '42501', message = 'Consultation request is unavailable';
  end if;

  return query
  select
    app_private.accepted_request_is_open(p_request_id),
    exists (
      select 1
      from app_private.user_contacts as contacts
      where contacts.user_id = v_actor_id
        and contacts.phone is not null
    ),
    case when v_actor_id = v_request.citizen_id
      then v_request.citizen_shares_phone else v_request.lawyer_shares_phone end,
    (select contact.phone from public.get_accepted_contact(p_request_id) as contact);
end;
$$;

-- Switches the caller's own number on, for this request only.
create or replace function public.start_my_phone_sharing(p_request_id uuid)
returns void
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
  if not app_private.is_active_contact_account(v_actor_id)
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active account with current consent required';
  end if;

  select request_record.* into v_request
  from public.consultation_requests as request_record
  where request_record.id = p_request_id
    and v_actor_id in (request_record.citizen_id, request_record.lawyer_id)
  for update;
  if not found then
    raise exception using errcode = '42501', message = 'Consultation request is unavailable';
  end if;
  if not app_private.accepted_request_is_open(p_request_id) then
    raise exception using errcode = '55000', message = 'Phone sharing needs an accepted request that has not ended';
  end if;
  if not exists (
    select 1
    from app_private.user_contacts as contacts
    where contacts.user_id = v_actor_id
      and contacts.phone is not null
  ) then
    raise exception using errcode = '55000', message = 'Save a phone number before sharing it';
  end if;

  if v_actor_id = v_request.citizen_id then
    update public.consultation_requests
    set citizen_shares_phone = true,
        citizen_phone_share_withdrawn_at = null
    where id = p_request_id;
  else
    update public.consultation_requests
    set lawyer_shares_phone = true,
        lawyer_phone_share_withdrawn_at = null
    where id = p_request_id;
  end if;
end;
$$;

revoke all on function app_private.accepted_request_is_open(uuid)
  from public, anon, authenticated;
revoke all on function app_private.stop_phone_sharing_with_case()
  from public, anon, authenticated;
revoke all on function public.get_my_phone_sharing(uuid) from public, anon;
revoke all on function public.start_my_phone_sharing(uuid) from public, anon;
grant execute on function public.get_my_phone_sharing(uuid) to authenticated;
grant execute on function public.start_my_phone_sharing(uuid) to authenticated;
