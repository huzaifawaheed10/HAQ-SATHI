-- Request, consent-gated contact, and private/shared case workflows.
-- Multi-record operations are atomic RPCs; clients have read-only table grants.

create or replace function public.submit_consultation_request(
  p_lawyer_id uuid,
  p_purpose public.consultation_purpose,
  p_description text,
  p_citizen_shares_phone boolean,
  p_idempotency_key uuid,
  p_article_numbers text[] default array[]::text[]
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_citizen_id uuid := (select auth.uid());
  v_request_id uuid;
  v_existing public.consultation_requests%rowtype;
  v_articles text[];
  v_existing_articles text[];
begin
  if v_citizen_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if not app_private.has_active_role('citizen')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active citizen account with current consent required';
  end if;
  if p_lawyer_id is null or p_purpose is null or p_idempotency_key is null
     or p_citizen_shares_phone is null
     or char_length(btrim(coalesce(p_description, ''))) not between 1 and 2000 then
    raise exception using errcode = '22023', message = 'Invalid consultation request';
  end if;
  if not app_private.article_numbers_valid(coalesce(p_article_numbers, array[]::text[])) then
    raise exception using errcode = '22023', message = 'Invalid article identifiers';
  end if;

  select coalesce(
    array_agg(normalized.article_no order by normalized.article_no),
    array[]::text[]
  ) into v_articles
  from (
    select distinct upper(btrim(article.article_no)) as article_no
    from unnest(coalesce(p_article_numbers, array[]::text[])) as article(article_no)
  ) as normalized;
  insert into public.consultation_requests (
    citizen_id, lawyer_id, purpose, description, citizen_shares_phone, idempotency_key
  ) values (
    v_citizen_id, p_lawyer_id, p_purpose, btrim(p_description),
    p_citizen_shares_phone, p_idempotency_key
  )
  on conflict (citizen_id, idempotency_key) do nothing
  returning id into v_request_id;

  if v_request_id is null then
    select request_record.* into v_existing
    from public.consultation_requests as request_record
    where request_record.citizen_id = v_citizen_id
      and request_record.idempotency_key = p_idempotency_key;
    select coalesce(array_agg(article.article_no order by article.article_no), array[]::text[])
      into v_existing_articles
    from public.request_articles as article
    where article.request_id = v_existing.id;

    if v_existing.lawyer_id is distinct from p_lawyer_id
       or v_existing.purpose is distinct from p_purpose
       or v_existing.description is distinct from btrim(p_description)
       or v_existing.citizen_shares_phone is distinct from p_citizen_shares_phone
       or v_existing_articles is distinct from v_articles then
      raise exception using errcode = '22023', message = 'Idempotency key reused with different request data';
    end if;
    return v_existing.id;
  end if;

  if not app_private.lock_verified_active_lawyer(p_lawyer_id) then
    raise exception using errcode = '42501', message = 'Selected lawyer is not accepting requests';
  end if;
  if not exists (
    select 1
    from public.lawyer_public_profiles as lawyer
    where lawyer.user_id = p_lawyer_id
      and lawyer.available
      and app_private.is_publicly_visible_lawyer(lawyer.user_id)
  ) then
    raise exception using errcode = '42501', message = 'Selected lawyer is not accepting requests';
  end if;

  insert into public.request_articles (request_id, article_no)
  select v_request_id, article.article_no
  from unnest(v_articles) as article(article_no);

  insert into public.notifications (recipient_id, kind, related_id)
  values (p_lawyer_id, 'consultation_received', v_request_id);
  return v_request_id;
end;
$$;

create or replace function public.decide_consultation_request(
  p_request_id uuid,
  p_decision public.consultation_status,
  p_lawyer_shares_phone boolean
)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_request public.consultation_requests%rowtype;
  v_decided_at timestamptz := now();
begin
  if (select auth.uid()) is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if p_decision is null or p_decision not in ('accepted', 'declined')
     or p_lawyer_shares_phone is null
     or (p_decision = 'declined' and p_lawyer_shares_phone) then
    raise exception using errcode = '22023', message = 'Invalid request decision or phone-sharing choice';
  end if;
  if not app_private.lock_verified_active_lawyer((select auth.uid())) then
    raise exception using errcode = '42501', message = 'Verified active lawyer with current consent required';
  end if;

  select request_record.* into v_request
  from public.consultation_requests as request_record
  where request_record.id = p_request_id
    and request_record.lawyer_id = (select auth.uid())
  for update;
  if not found or v_request.status <> 'sent' then
    raise exception using errcode = '55000', message = 'Request is unavailable or already decided';
  end if;

  update public.consultation_requests
  set status = p_decision,
      lawyer_shares_phone = case when p_decision = 'accepted' then p_lawyer_shares_phone else false end,
      decided_at = v_decided_at
  where id = p_request_id;
  insert into public.notifications (recipient_id, kind, related_id)
  values (v_request.citizen_id, 'consultation_decided', p_request_id);
  return v_decided_at;
end;
$$;

-- A participant can revoke their own phone choice. This deliberately remains
-- available after account suspension or a consent-version change; it only reduces
-- access and cannot disclose contact data.
create or replace function public.withdraw_my_phone_sharing(p_request_id uuid)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_request public.consultation_requests%rowtype;
  v_withdrawn_at timestamptz;
begin
  if v_actor_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;

  select request_record.* into v_request
  from public.consultation_requests as request_record
  where request_record.id = p_request_id
    and v_actor_id in (request_record.citizen_id, request_record.lawyer_id)
  for update;
  if not found then
    raise exception using errcode = '42501', message = 'Consultation request is unavailable';
  end if;
  if v_request.status not in ('sent', 'accepted') then
    raise exception using errcode = '55000', message = 'Phone sharing is no longer active for this request';
  end if;

  if v_actor_id = v_request.citizen_id then
    if not v_request.citizen_shares_phone then
      if v_request.citizen_phone_share_withdrawn_at is not null then
        return v_request.citizen_phone_share_withdrawn_at;
      end if;
      raise exception using errcode = '55000', message = 'Citizen phone sharing is not active';
    end if;
    update public.consultation_requests
    set citizen_shares_phone = false,
        citizen_phone_share_withdrawn_at = now()
    where id = p_request_id
    returning citizen_phone_share_withdrawn_at into v_withdrawn_at;
  else
    if not v_request.lawyer_shares_phone then
      if v_request.lawyer_phone_share_withdrawn_at is not null then
        return v_request.lawyer_phone_share_withdrawn_at;
      end if;
      raise exception using errcode = '55000', message = 'Lawyer phone sharing is not active';
    end if;
    update public.consultation_requests
    set lawyer_shares_phone = false,
        lawyer_phone_share_withdrawn_at = now()
    where id = p_request_id
    returning lawyer_phone_share_withdrawn_at into v_withdrawn_at;
  end if;
  return v_withdrawn_at;
end;
$$;

create or replace function public.get_accepted_contact(p_request_id uuid)
returns table (user_id uuid, phone text)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_target_user_id uuid;
  v_target_shares_phone boolean;
begin
  if v_actor_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if not app_private.is_active_contact_account(v_actor_id)
     or not app_private.has_current_consent() then
    return;
  end if;

  select
    case when request_record.citizen_id = v_actor_id
      then request_record.lawyer_id else request_record.citizen_id end,
    case when request_record.citizen_id = v_actor_id
      then request_record.lawyer_shares_phone else request_record.citizen_shares_phone end
  into v_target_user_id, v_target_shares_phone
  from public.consultation_requests as request_record
  where request_record.id = p_request_id
    and request_record.status = 'accepted'
    and v_actor_id in (request_record.citizen_id, request_record.lawyer_id);

  if v_target_user_id is null
     or not coalesce(v_target_shares_phone, false)
     or not app_private.is_active_contact_account(v_target_user_id)
     or not app_private.user_has_current_consent(v_target_user_id) then
    return;
  end if;

  return query
  select v_target_user_id, contacts.phone
  from app_private.user_contacts as contacts
  where contacts.user_id = v_target_user_id
    and contacts.phone is not null;
end;
$$;

create or replace function public.get_my_cases()
returns table (
  case_id uuid,
  title text,
  court text,
  case_type text,
  stage text,
  progress_percent smallint,
  hearing_at timestamptz,
  client_name text,
  private_notes text,
  reminder_minutes integer,
  fee_amount_paisa bigint,
  payment_status text,
  paid_at timestamptz,
  created_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    case_record.id,
    case_record.title,
    case_record.court,
    case_record.case_type,
    case_record.stage::text,
    case_record.progress_percent,
    case_record.hearing_at,
    private_record.client_name,
    private_record.notes,
    private_record.reminder_minutes,
    private_record.fee_amount_paisa,
    private_record.payment_status::text,
    private_record.paid_at,
    case_record.created_at
  from app_private.cases as case_record
  join app_private.case_private as private_record on private_record.case_id = case_record.id
  where case_record.lawyer_id = (select auth.uid())
    and app_private.has_verified_active_lawyer()
    and app_private.has_current_consent()
  order by case_record.created_at desc, case_record.id desc;
$$;

create or replace function public.create_case(
  p_accepted_request_id uuid,
  p_title text,
  p_client_name text,
  p_court text,
  p_case_type text,
  p_hearing_at timestamptz,
  p_reminder_minutes integer,
  p_private_notes text,
  p_fee_amount_paisa bigint,
  p_payment_status text,
  p_share_with_client boolean
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_lawyer_id uuid := (select auth.uid());
  v_citizen_id uuid;
  v_case_id uuid;
  v_payment_status app_private.payment_status;
begin
  if v_lawyer_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if not app_private.lock_verified_active_lawyer(v_lawyer_id) then
    raise exception using errcode = '42501', message = 'Verified active lawyer with current consent required';
  end if;
  if char_length(btrim(coalesce(p_title, ''))) not between 1 and 200
     or char_length(btrim(coalesce(p_client_name, ''))) not between 1 and 160
     or char_length(btrim(coalesce(p_court, ''))) not between 1 and 160
     or char_length(btrim(coalesce(p_case_type, ''))) not between 1 and 120
     or (p_private_notes is not null and char_length(p_private_notes) > 12000)
     or (p_reminder_minutes is not null and p_reminder_minutes not between 0 and 10080)
     or p_fee_amount_paisa is null or p_fee_amount_paisa < 0
     or p_share_with_client is null then
    raise exception using errcode = '22023', message = 'Invalid case details or sharing choice';
  end if;
  if p_payment_status is null or p_payment_status not in ('unpaid', 'free') then
    raise exception using errcode = '22023', message = 'New cases cannot be marked paid';
  end if;
  v_payment_status := p_payment_status::app_private.payment_status;
  if (v_payment_status = 'free' and p_fee_amount_paisa <> 0)
     or (v_payment_status = 'unpaid' and p_fee_amount_paisa = 0) then
    raise exception using errcode = '22023', message = 'Fee and payment status do not match';
  end if;
  if p_share_with_client and p_accepted_request_id is null then
    raise exception using errcode = '22023', message = 'A shared case must link to an accepted consultation';
  end if;

  if p_accepted_request_id is not null then
    select request_record.citizen_id into v_citizen_id
    from public.consultation_requests as request_record
    where request_record.id = p_accepted_request_id
      and request_record.lawyer_id = v_lawyer_id
      and request_record.status = 'accepted'
    for update;
    if v_citizen_id is null then
      raise exception using errcode = '42501', message = 'Case must link to your accepted consultation';
    end if;
  end if;

  if p_share_with_client and (
    not app_private.is_active_contact_account(v_citizen_id)
    or not app_private.user_has_current_consent(v_citizen_id)
  ) then
    raise exception using errcode = '42501',
      message = 'Active client with current consent required for case sharing';
  end if;

  insert into app_private.cases (
    lawyer_id, accepted_request_id, selected_citizen_id, title, court, case_type,
    stage, hearing_at
  ) values (
    v_lawyer_id, p_accepted_request_id, v_citizen_id,
    btrim(p_title), btrim(p_court), btrim(p_case_type), 'filed', p_hearing_at
  ) returning id into v_case_id;

  insert into app_private.case_private (
    case_id, client_name, notes, reminder_minutes, fee_amount_paisa, payment_status
  ) values (
    v_case_id, btrim(p_client_name), p_private_notes, p_reminder_minutes,
    p_fee_amount_paisa, v_payment_status
  );

  if p_share_with_client then
    insert into public.case_shares (
      case_id, lawyer_user_id, citizen_id, title, court, stage, hearing_at
    ) values (
      v_case_id, v_lawyer_id, v_citizen_id, btrim(p_title), btrim(p_court), 'filed', p_hearing_at
    );
    insert into public.notifications (recipient_id, kind, related_id)
    values (v_citizen_id, 'case_shared', v_case_id);
  end if;
  return v_case_id;
end;
$$;

create or replace function public.update_case(
  p_case_id uuid,
  p_title text,
  p_client_name text,
  p_court text,
  p_case_type text,
  p_hearing_at timestamptz,
  p_reminder_minutes integer,
  p_private_notes text,
  p_fee_amount_paisa bigint
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_case app_private.cases%rowtype;
  v_private app_private.case_private%rowtype;
begin
  if (select auth.uid()) is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if not app_private.lock_verified_active_lawyer((select auth.uid())) then
    raise exception using errcode = '42501', message = 'Verified active lawyer with current consent required';
  end if;
  if char_length(btrim(coalesce(p_title, ''))) not between 1 and 200
     or char_length(btrim(coalesce(p_client_name, ''))) not between 1 and 160
     or char_length(btrim(coalesce(p_court, ''))) not between 1 and 160
     or char_length(btrim(coalesce(p_case_type, ''))) not between 1 and 120
     or (p_private_notes is not null and char_length(p_private_notes) > 12000)
     or (p_reminder_minutes is not null and p_reminder_minutes not between 0 and 10080)
     or p_fee_amount_paisa is null or p_fee_amount_paisa < 0 then
    raise exception using errcode = '22023', message = 'Invalid case details';
  end if;

  select case_record.* into v_case
  from app_private.cases as case_record
  where case_record.id = p_case_id
    and case_record.lawyer_id = (select auth.uid())
  for update;
  if not found or v_case.stage = 'closed' then
    raise exception using errcode = '55000', message = 'Case is unavailable or closed';
  end if;

  select private_record.* into v_private
  from app_private.case_private as private_record
  where private_record.case_id = p_case_id
  for update;
  if not found then
    raise exception using errcode = '55000', message = 'Private case details are unavailable';
  end if;
  if (v_private.payment_status = 'free' and p_fee_amount_paisa <> 0)
     or (v_private.payment_status in ('unpaid', 'paid') and p_fee_amount_paisa = 0)
     or (v_private.payment_status = 'paid'
       and p_fee_amount_paisa <> v_private.fee_amount_paisa) then
    raise exception using errcode = '55000', message = 'Fee must match the case payment state';
  end if;

  update app_private.cases
  set title = btrim(p_title),
      court = btrim(p_court),
      case_type = btrim(p_case_type),
      hearing_at = p_hearing_at
  where id = p_case_id;

  update app_private.case_private
  set client_name = btrim(p_client_name),
      notes = p_private_notes,
      reminder_minutes = p_reminder_minutes,
      fee_amount_paisa = p_fee_amount_paisa
  where case_id = p_case_id;

  update public.case_shares
  set title = btrim(p_title),
      court = btrim(p_court),
      hearing_at = p_hearing_at
  where case_id = p_case_id
    and withdrawn_at is null;
end;
$$;

create or replace function public.advance_case_stage(
  p_case_id uuid,
  p_next_stage public.case_stage
)
returns public.case_stage
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_case app_private.cases%rowtype;
  v_expected_stage public.case_stage;
  v_shared_client_id uuid;
begin
  if not app_private.lock_verified_active_lawyer((select auth.uid())) then
    raise exception using errcode = '42501', message = 'Verified active lawyer with current consent required';
  end if;
  select case_record.* into v_case
  from app_private.cases as case_record
  where case_record.id = p_case_id
    and case_record.lawyer_id = (select auth.uid())
  for update;
  if not found then
    raise exception using errcode = '42501', message = 'Case not found';
  end if;

  v_expected_stage := case v_case.stage
    when 'filed' then 'hearing'::public.case_stage
    when 'hearing' then 'evidence'::public.case_stage
    when 'evidence' then 'arguments'::public.case_stage
    when 'arguments' then 'judgment'::public.case_stage
    when 'judgment' then 'closed'::public.case_stage
    else null
  end;
  if p_next_stage is null or v_expected_stage is null or p_next_stage <> v_expected_stage then
    raise exception using errcode = '22023', message = 'Invalid case stage transition';
  end if;

  update app_private.cases
  set stage = p_next_stage,
      closed_at = case when p_next_stage = 'closed' then now() else null end
  where id = p_case_id;
  update public.case_shares
  set stage = p_next_stage
  where case_id = p_case_id
    and withdrawn_at is null
  returning citizen_id into v_shared_client_id;
  if v_shared_client_id is not null then
    insert into public.notifications (recipient_id, kind, related_id)
    values (v_shared_client_id, 'case_stage_changed', p_case_id);
  end if;
  return p_next_stage;
end;
$$;

create or replace function public.post_case_update(
  p_case_id uuid,
  p_body text,
  p_visible_to_client boolean
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_update_id uuid;
  v_citizen_id uuid;
begin
  if not app_private.lock_verified_active_lawyer((select auth.uid())) then
    raise exception using errcode = '42501', message = 'Verified active lawyer with current consent required';
  end if;
  if p_visible_to_client is null
     or char_length(btrim(coalesce(p_body, ''))) not between 1 and 4000 then
    raise exception using errcode = '22023', message = 'Invalid case update';
  end if;
  perform 1
  from app_private.cases as case_record
  where case_record.id = p_case_id
    and case_record.lawyer_id = (select auth.uid())
    and case_record.stage <> 'closed'
  for update;
  if not found then
    raise exception using errcode = '42501', message = 'Open case not found';
  end if;
  select case_share.citizen_id into v_citizen_id
  from public.case_shares as case_share
  where case_share.case_id = p_case_id
    and case_share.withdrawn_at is null;
  if p_visible_to_client and v_citizen_id is null then
    raise exception using errcode = '22023', message = 'Case has not been explicitly shared with a client';
  end if;

  insert into public.case_updates (case_id, lawyer_user_id, body, visible_to_client)
  values (p_case_id, (select auth.uid()), btrim(p_body), p_visible_to_client)
  returning id into v_update_id;
  if p_visible_to_client then
    insert into public.notifications (recipient_id, kind, related_id)
    values (v_citizen_id, 'case_update_shared', p_case_id);
  end if;
  return v_update_id;
end;
$$;

create or replace function public.mark_case_paid(p_case_id uuid)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_paid_at timestamptz := now();
begin
  if not app_private.lock_verified_active_lawyer((select auth.uid())) then
    raise exception using errcode = '42501', message = 'Verified active lawyer with current consent required';
  end if;
  perform 1
  from app_private.cases as case_record
  where case_record.id = p_case_id
    and case_record.lawyer_id = (select auth.uid())
  for update;
  if not found then
    raise exception using errcode = '42501', message = 'Case not found';
  end if;
  update app_private.case_private
  set payment_status = 'paid', paid_at = v_paid_at
  where case_id = p_case_id
    and payment_status = 'unpaid'
    and fee_amount_paisa > 0;
  if not found then
    raise exception using errcode = '55000', message = 'Unpaid fee not found for this lawyer';
  end if;
  return v_paid_at;
end;
$$;

-- Stop future case projection updates while retaining the last shared snapshot
-- and already-visible updates for the client as read-only history. A privacy
-- revocation is allowed during lawyer suspension or stale consent, but not after
-- account deactivation. It returns no private case fields.
create or replace function public.withdraw_case_sharing(p_case_id uuid)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_lawyer_id uuid := (select auth.uid());
  v_credential_status app_private.lawyer_application_status;
  v_role app_private.account_role;
  v_is_active boolean;
  v_citizen_id uuid;
  v_withdrawn_at timestamptz;
begin
  if v_lawyer_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;

  -- Keep the credentials -> account-role lock order used by lawyer workflows
  -- and suspension. Unlike case edits, revocation requires neither current
  -- consent nor a verified (non-suspended) credential state.
  select credentials.status into v_credential_status
  from app_private.lawyer_credentials as credentials
  where credentials.lawyer_user_id = v_lawyer_id
  for update;
  if not found
     or v_credential_status is null
     or v_credential_status not in ('verified', 'suspended') then
    raise exception using errcode = '42501', message = 'Verified or suspended lawyer account required';
  end if;

  select account_role.role, account_role.is_active
  into v_role, v_is_active
  from app_private.account_roles as account_role
  where account_role.user_id = v_lawyer_id
  for update;
  if not found or v_role is distinct from 'lawyer' or v_is_active is not true then
    raise exception using errcode = '42501', message = 'Active lawyer account required';
  end if;

  perform 1
  from app_private.cases as case_record
  where case_record.id = p_case_id
    and case_record.lawyer_id = v_lawyer_id
  for update;
  if not found then
    raise exception using errcode = '42501', message = 'Case not found';
  end if;

  select case_share.citizen_id, case_share.withdrawn_at
  into v_citizen_id, v_withdrawn_at
  from public.case_shares as case_share
  where case_share.case_id = p_case_id
  for update;
  if not found then
    raise exception using errcode = '55000', message = 'Case is not shared with a client';
  end if;
  if v_withdrawn_at is null then
    update public.case_shares
    set withdrawn_at = now()
    where case_id = p_case_id
    returning withdrawn_at into v_withdrawn_at;
    insert into public.notifications (recipient_id, kind, related_id)
    values (v_citizen_id, 'case_sharing_withdrawn', p_case_id);
  end if;
  return v_withdrawn_at;
end;
$$;

revoke all on function public.submit_consultation_request(
  uuid, public.consultation_purpose, text, boolean, uuid, text[]
) from public, anon;
revoke all on function public.decide_consultation_request(uuid, public.consultation_status, boolean)
  from public, anon;
revoke all on function public.get_accepted_contact(uuid) from public, anon;
revoke all on function public.withdraw_my_phone_sharing(uuid) from public, anon;
revoke all on function public.get_my_cases() from public, anon;
revoke all on function public.create_case(
  uuid, text, text, text, text, timestamptz, integer, text, bigint, text, boolean
) from public, anon;
revoke all on function public.update_case(
  uuid, text, text, text, text, timestamptz, integer, text, bigint
) from public, anon;
revoke all on function public.advance_case_stage(uuid, public.case_stage) from public, anon;
revoke all on function public.post_case_update(uuid, text, boolean) from public, anon;
revoke all on function public.mark_case_paid(uuid) from public, anon;
revoke all on function public.withdraw_case_sharing(uuid) from public, anon;

grant execute on function public.submit_consultation_request(
  uuid, public.consultation_purpose, text, boolean, uuid, text[]
) to authenticated;
grant execute on function public.decide_consultation_request(uuid, public.consultation_status, boolean)
  to authenticated;
grant execute on function public.get_accepted_contact(uuid) to authenticated;
grant execute on function public.withdraw_my_phone_sharing(uuid) to authenticated;
grant execute on function public.get_my_cases() to authenticated;
grant execute on function public.create_case(
  uuid, text, text, text, text, timestamptz, integer, text, bigint, text, boolean
) to authenticated;
grant execute on function public.update_case(
  uuid, text, text, text, text, timestamptz, integer, text, bigint
) to authenticated;
grant execute on function public.advance_case_stage(uuid, public.case_stage) to authenticated;
grant execute on function public.post_case_update(uuid, text, boolean) to authenticated;
grant execute on function public.mark_case_paid(uuid) to authenticated;
grant execute on function public.withdraw_case_sharing(uuid) to authenticated;
