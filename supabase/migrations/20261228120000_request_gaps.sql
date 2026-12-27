-- The owner's decisions of 28 December 2026 that need the server:
--
-- 1. Sending a request needs a name. A citizen has one open request per lawyer.
-- 2. A citizen can cancel a request that has no answer yet.
-- 3. The lawyer sees the name and city with a request that is new or accepted.
-- 4. When a lawyer application is approved, that person's own requests as a
--    citizen end, unless they have a case.
--
-- Only new functions and triggers. Tests: request_gaps_test.sql. To take it out
-- again: supabase/undo/request_gaps.sql.

-- 1. A name, and one open request per lawyer --------------------------------

-- Runs after the insert: a request that is sent again with the key of one that
-- arrived inserts nothing, so it is still confirmed.
create or replace function app_private.check_new_consultation_request()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Rows written by the owner of the database, with nobody signed in, are not
  -- checked.
  if (select auth.uid()) is null then
    return null;
  end if;
  -- Requests sent at the same moment wait here, so that each one is seen.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(
      'haqsathi.open_request.' || new.citizen_id::text || new.lawyer_id::text, 0
    )
  );
  if exists (
    select 1
    from public.consultation_requests as request_record
    where request_record.citizen_id = new.citizen_id
      and request_record.lawyer_id = new.lawyer_id
      and request_record.id <> new.id
      and (
        request_record.status = 'sent'
        or (
          request_record.status = 'accepted'
          and not exists (
            select 1
            from app_private.cases as case_record
            where case_record.accepted_request_id = request_record.id
          )
        )
      )
  ) then
    raise exception using errcode = 'PT409',
      message = 'A request to this lawyer is still open';
  end if;
  return null;
end;
$$;

revoke all on function app_private.check_new_consultation_request()
  from public, anon, authenticated;
create trigger consultation_requests_one_open
  after insert on public.consultation_requests
  for each row execute function app_private.check_new_consultation_request();

-- Separate from the rule above, so that a person without a name is told about
-- the name. It does not apply to a request that could not be sent anyway.
create or replace function app_private.require_name_for_request()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is not null and not exists (
    select 1
    from public.profiles as profile
    where profile.user_id = new.citizen_id
      and btrim(coalesce(profile.display_name, '')) <> ''
  ) then
    raise exception using errcode = 'PT422',
      message = 'A name is needed to send a request';
  end if;
  return null;
end;
$$;

revoke all on function app_private.require_name_for_request()
  from public, anon, authenticated;
create trigger consultation_requests_name
  after insert on public.consultation_requests
  for each row execute function app_private.require_name_for_request();

-- 2. Cancel a request that has no answer ------------------------------------

-- Like ending one, this needs no current consent: people can always take back
-- what they sent.
create or replace function public.cancel_consultation_request(p_request_id uuid)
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

  -- A lawyer who is deciding holds the same row, so the decision is waited for
  -- and then seen below.
  select request_record.* into v_request
  from public.consultation_requests as request_record
  where request_record.id = p_request_id
    and request_record.citizen_id = v_actor_id
  for update;
  if not found then
    raise exception using errcode = '42501', message = 'Consultation request is unavailable';
  end if;
  if v_request.status <> 'sent' then
    raise exception using errcode = '55000', message = 'Only a request without an answer can be cancelled';
  end if;

  update public.consultation_requests
  set status = 'cancelled', decided_at = now()
  where id = p_request_id;
  insert into public.notifications (recipient_id, kind, related_id)
  values (v_request.lawyer_id, 'consultation_cancelled', p_request_id);
  return now();
end;
$$;

revoke all on function public.cancel_consultation_request(uuid) from public, anon;
grant execute on function public.cancel_consultation_request(uuid) to authenticated;

-- 3. The name and city on a request -----------------------------------------

-- For the signed-in verified lawyer only, and only for their own requests that
-- are new or accepted. Never a phone number.
create or replace function public.get_my_request_citizens()
returns table (request_id uuid, display_name text, city text)
language sql
stable
security definer
set search_path = ''
as $$
  select request_record.id, profile.display_name, profile.city
  from public.consultation_requests as request_record
  join public.profiles as profile on profile.user_id = request_record.citizen_id
  where request_record.lawyer_id = (select auth.uid())
    and request_record.status in ('sent', 'accepted')
    and app_private.has_active_role('lawyer')
    and app_private.has_current_consent()
    and exists (
      select 1
      from app_private.lawyer_credentials as credentials
      where credentials.lawyer_user_id = (select auth.uid())
        and credentials.status = 'verified'
    );
$$;

revoke all on function public.get_my_request_citizens() from public, anon;
grant execute on function public.get_my_request_citizens() to authenticated;

-- 4. A new lawyer's own requests end ----------------------------------------

create or replace function app_private.end_new_lawyer_requests()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_request record;
begin
  if old.status <> 'pending' or new.status <> 'verified' then
    return null;
  end if;
  for v_request in
    select request_record.id, request_record.lawyer_id
    from public.consultation_requests as request_record
    where request_record.citizen_id = new.lawyer_user_id
      and request_record.status in ('sent', 'accepted')
      and not exists (
        select 1
        from app_private.cases as case_record
        where case_record.accepted_request_id = request_record.id
      )
    for update of request_record
  loop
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
    values (v_request.lawyer_id, 'consultation_cancelled', v_request.id);
  end loop;
  return null;
end;
$$;

revoke all on function app_private.end_new_lawyer_requests()
  from public, anon, authenticated;
create trigger lawyer_credentials_end_own_requests
  after update of status on app_private.lawyer_credentials
  for each row execute function app_private.end_new_lawyer_requests();
