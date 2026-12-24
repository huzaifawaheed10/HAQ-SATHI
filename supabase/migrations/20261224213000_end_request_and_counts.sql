-- The owner's decisions of 24 December 2026 that need the server:
--
-- 1. Either person can end an accepted request that has no case. That also
--    ends phone sharing.
-- 2. Suspending a lawyer switches phone sharing off for good.
-- 3. Only people who are signed in can read the lawyer list and the profiles.
-- 4. Openings of an article are counted, never who opened it (FR-37).
--
-- Tests: end_request_and_counts_test.sql, phone_sharing_test.sql and
-- core_rls_workflows_test.sql. To take it out again:
-- supabase/undo/end_request_and_counts.sql.

-- 1. End an accepted request -------------------------------------------------

-- Whether the caller can end this request. False for anybody else's request.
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

-- A request with a case ends with its case instead. Like switching sharing
-- off, this needs no current consent: people can always take back what they
-- share.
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

revoke all on function public.can_end_consultation_request(uuid) from public, anon;
revoke all on function public.end_consultation_request(uuid) from public, anon;
grant execute on function public.can_end_consultation_request(uuid) to authenticated;
grant execute on function public.end_consultation_request(uuid) to authenticated;

-- 2. A suspension switches phone sharing off for good ------------------------

-- Lawyers who are suspended already.
update public.consultation_requests
set citizen_phone_share_withdrawn_at =
      case when citizen_shares_phone then now() else citizen_phone_share_withdrawn_at end,
    citizen_shares_phone = false,
    lawyer_phone_share_withdrawn_at =
      case when lawyer_shares_phone then now() else lawyer_phone_share_withdrawn_at end,
    lawyer_shares_phone = false
where (citizen_shares_phone or lawyer_shares_phone)
  and lawyer_id in (
    select credentials.lawyer_user_id
    from app_private.lawyer_credentials as credentials
    where credentials.status = 'suspended'
  );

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

  -- Accepted requests stay, but no number is shared on them any more. Lifting
  -- the suspension does not switch it on again. Every accepted request is
  -- locked first, so that a citizen who is switching sharing on right now is
  -- waited for.
  perform 1
  from public.consultation_requests as request_record
  where request_record.lawyer_id = p_lawyer_user_id
    and request_record.status = 'accepted'
  order by request_record.id
  for update;
  update public.consultation_requests
  set citizen_phone_share_withdrawn_at =
        case when citizen_shares_phone then now() else citizen_phone_share_withdrawn_at end,
      citizen_shares_phone = false,
      lawyer_phone_share_withdrawn_at =
        case when lawyer_shares_phone then now() else lawyer_phone_share_withdrawn_at end,
      lawyer_shares_phone = false
  where lawyer_id = p_lawyer_user_id
    and (citizen_shares_phone or lawyer_shares_phone);

  insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
  values (p_actor_id, 'lawyer_suspended', 'lawyer', p_lawyer_user_id::text, btrim(p_reason));
end;
$$;

-- While the lawyer is suspended nobody can switch it on again either.
create or replace function public.get_my_phone_sharing(p_request_id uuid)
returns table (
  -- The request is accepted and has not ended, and both accounts are active.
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
    app_private.accepted_request_is_open(p_request_id)
      and app_private.is_active_contact_account(v_request.lawyer_id)
      and app_private.is_active_contact_account(v_request.citizen_id),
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
  -- Checked after the lock, so that a suspension that was under way is seen.
  if not app_private.is_active_contact_account(v_request.lawyer_id)
     or not app_private.is_active_contact_account(v_request.citizen_id) then
    raise exception using errcode = '55000', message = 'Phone sharing needs two active accounts';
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

-- 3. The lawyer list is for people who are signed in -------------------------

alter policy lawyer_public_profiles_select_directory on public.lawyer_public_profiles
  to authenticated;
alter policy lawyer_practice_areas_read_directory on public.lawyer_practice_areas
  to authenticated;
alter policy lawyer_languages_read_directory on public.lawyer_languages
  to authenticated;
alter policy lawyer_courts_read_directory on public.lawyer_courts
  to authenticated;
revoke select on table public.lawyer_public_profiles from anon;
revoke select on table public.lawyer_practice_areas from anon;
revoke select on table public.lawyer_languages from anon;
revoke select on table public.lawyer_courts from anon;
revoke execute on function app_private.is_publicly_visible_lawyer(uuid) from anon;

-- 4. How often an article is opened ------------------------------------------

-- One number for each article and day. Nothing here can say who opened it, or
-- what they had asked.
create table app_private.article_openings (
  article_no text not null
    check (article_no ~ '^(8|9|1[0-9]|2[0-8])[A-Z]?$'),
  opened_on date not null,
  openings integer not null check (openings between 1 and 200),
  primary key (article_no, opened_on)
);
alter table app_private.article_openings enable row level security;
revoke all on table app_private.article_openings from public, anon, authenticated;

-- Adds one opening of today. A limit for each person would need a list of who
-- opened what, so the limit is for each article and day: after 200 openings
-- nothing more is added. It answers the same way then.
create or replace function public.count_article_opening(p_article_no text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not app_private.has_active_role('citizen')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active citizen account with current consent required';
  end if;
  if p_article_no is null
     or p_article_no !~ '^(8|9|1[0-9]|2[0-8])[A-Z]?$' then
    raise exception using errcode = '22023', message = 'Unknown article';
  end if;

  insert into app_private.article_openings as counted (article_no, opened_on, openings)
  values (p_article_no, (now() at time zone 'Asia/Karachi')::date, 1)
  on conflict (article_no, opened_on) do update
  set openings = counted.openings + 1
  where counted.openings < 200;
end;
$$;

-- The ten articles that were opened most in the last 30 days. One with fewer
-- than five openings is left out, so that a number never points to one person.
create or replace function public.admin_get_article_openings()
returns table (article_no text, openings bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not app_private.has_active_role('admin')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active administrator with current consent required';
  end if;

  return query
  select counted.article_no, sum(counted.openings)
  from app_private.article_openings as counted
  where counted.opened_on > (now() at time zone 'Asia/Karachi')::date - 30
  group by counted.article_no
  having sum(counted.openings) >= 5
  order by sum(counted.openings) desc, counted.article_no
  limit 10;
end;
$$;

revoke all on function public.count_article_opening(text) from public, anon;
revoke all on function public.admin_get_article_openings() from public, anon;
grant execute on function public.count_article_opening(text) to authenticated;
grant execute on function public.admin_get_article_openings() to authenticated;
