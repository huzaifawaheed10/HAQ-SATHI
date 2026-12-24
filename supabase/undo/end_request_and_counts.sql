-- Takes end_request_and_counts.sql out again. One statement: all of it, or
-- nothing.
--
-- The counted openings are deleted. Requests that were ended stay cancelled,
-- and sharing that was switched off stays off.
--
-- Afterwards mark it as undone, so that the next `supabase db push` applies it
-- again: supabase migration repair --status reverted <version>
do $undo$
begin
drop function public.admin_get_article_openings();
drop function public.count_article_opening(text);
drop table app_private.article_openings;
drop function public.end_consultation_request(uuid);
drop function public.can_end_consultation_request(uuid);

create or replace function app_private.suspend_verified_lawyer(
  p_lawyer_user_id uuid,
  p_actor_id uuid,
  p_reason text
)
returns void
language plpgsql
set search_path = ''
as $$
declare
  v_credentials app_private.lawyer_credentials%rowtype;
  v_role app_private.account_role;
  v_pending_request record;
begin
  if p_actor_id is null
     or p_actor_id is distinct from (select auth.uid())
     or not app_private.has_active_role('admin')
     or not app_private.has_current_consent()
     or p_lawyer_user_id is null
     or p_actor_id = p_lawyer_user_id then
    raise exception using errcode = '42501', message = 'Invalid administrator or lawyer identity';
  end if;
  if char_length(btrim(coalesce(p_reason, ''))) not between 1 and 1000 then
    raise exception using errcode = '22023', message = 'A suspension reason is required';
  end if;

  select credentials.* into v_credentials
  from app_private.lawyer_credentials as credentials
  where credentials.lawyer_user_id = p_lawyer_user_id
  for update;
  if not found or v_credentials.status <> 'verified' then
    raise exception using errcode = '55000', message = 'Lawyer is not in a verified state';
  end if;

  select account_role.role into v_role
  from app_private.account_roles as account_role
  where account_role.user_id = p_lawyer_user_id
  for update;
  if not found or v_role <> 'lawyer' then
    raise exception using errcode = '55000', message = 'Account is not a lawyer';
  end if;

  update app_private.lawyer_credentials
  set status = 'suspended',
      suspension_reason = btrim(p_reason),
      rejection_reason = null,
      reviewed_by = p_actor_id,
      reviewed_at = now()
  where lawyer_user_id = p_lawyer_user_id;

  update public.lawyer_public_profiles
  set is_listed = false
  where user_id = p_lawyer_user_id;

  -- Serialize with request creation/decisions, then cancel and notify every
  -- still-pending request in deterministic ID order.
  for v_pending_request in
    select request_record.id, request_record.citizen_id
    from public.consultation_requests as request_record
    where request_record.lawyer_id = p_lawyer_user_id
      and request_record.status = 'sent'
    order by request_record.id
    for update
  loop
    update public.consultation_requests
    set status = 'cancelled',
        decided_at = now()
    where id = v_pending_request.id
      and status = 'sent';
    if found then
      insert into public.notifications (recipient_id, kind, related_id)
      values (v_pending_request.citizen_id, 'consultation_cancelled', v_pending_request.id);
    end if;
  end loop;

  insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
  values (p_actor_id, 'lawyer_suspended', 'lawyer', p_lawyer_user_id::text, btrim(p_reason));
end;
$$;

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

alter policy lawyer_public_profiles_select_directory on public.lawyer_public_profiles
  to anon, authenticated;
alter policy lawyer_practice_areas_read_directory on public.lawyer_practice_areas
  to anon, authenticated;
alter policy lawyer_languages_read_directory on public.lawyer_languages
  to anon, authenticated;
alter policy lawyer_courts_read_directory on public.lawyer_courts
  to anon, authenticated;
-- Both roles again, in the order of before.
revoke select on table public.lawyer_public_profiles from authenticated;
grant select on table public.lawyer_public_profiles to anon, authenticated;
revoke select, delete on table public.lawyer_practice_areas from authenticated;
grant select on table public.lawyer_practice_areas to anon, authenticated;
grant delete on table public.lawyer_practice_areas to authenticated;
revoke select, delete on table public.lawyer_languages from authenticated;
grant select on table public.lawyer_languages to anon, authenticated;
grant delete on table public.lawyer_languages to authenticated;
revoke select, delete on table public.lawyer_courts from authenticated;
grant select on table public.lawyer_courts to anon, authenticated;
grant delete on table public.lawyer_courts to authenticated;
revoke execute on function app_private.is_publicly_visible_lawyer(uuid) from authenticated;
grant execute on function app_private.is_publicly_visible_lawyer(uuid) to anon, authenticated;
end;
$undo$;
