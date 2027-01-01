-- Participant-facing reads that the core schema could not serve, plus earnings.
-- No table grants or RLS policies are widened: each function repeats the
-- authorization rule of the rows it reads and returns only the listed fields.

-- FR-16/17: request lists with the counterpart's name. profiles is owner-only
-- and an unlisted lawyer leaves the directory, so a direct join cannot supply it.
create function public.get_my_consultation_requests(
  p_status public.consultation_status default null,
  p_limit integer default 50,
  p_before_created_at timestamptz default null,
  p_before_request_id uuid default null
)
returns table (
  request_id uuid,
  my_side text,
  counterpart_id uuid,
  counterpart_name text,
  purpose public.consultation_purpose,
  description text,
  article_numbers text[],
  status public.consultation_status,
  my_phone_shared boolean,
  counterpart_phone_shared boolean,
  created_at timestamptz,
  decided_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_as_citizen boolean;
  v_as_lawyer boolean;
begin
  if v_actor_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if p_limit is null or p_limit not between 1 and 100 then
    raise exception using errcode = '22023', message = 'Limit must be between 1 and 100';
  end if;
  if (p_before_created_at is null) <> (p_before_request_id is null) then
    raise exception using errcode = '22023', message = 'Both request cursor values must be supplied together';
  end if;

  -- Same rule as consultation_requests_select_participant.
  v_as_citizen := app_private.has_active_role('citizen') and app_private.has_current_consent();
  v_as_lawyer := app_private.has_verified_active_lawyer();

  return query
  select
    request_record.id,
    case when request_record.citizen_id = v_actor_id then 'citizen' else 'lawyer' end,
    counterpart.user_id,
    counterpart.display_name,
    request_record.purpose,
    request_record.description,
    array(
      select article.article_no
      from public.request_articles as article
      where article.request_id = request_record.id
      order by article.article_no
    ),
    request_record.status,
    case when request_record.citizen_id = v_actor_id
      then request_record.citizen_shares_phone else request_record.lawyer_shares_phone end,
    case when request_record.citizen_id = v_actor_id
      then request_record.lawyer_shares_phone else request_record.citizen_shares_phone end,
    request_record.created_at,
    request_record.decided_at
  from public.consultation_requests as request_record
  join public.profiles as counterpart
    on counterpart.user_id = case when request_record.citizen_id = v_actor_id
      then request_record.lawyer_id else request_record.citizen_id end
  where ((v_as_citizen and request_record.citizen_id = v_actor_id)
      or (v_as_lawyer and request_record.lawyer_id = v_actor_id))
    and (p_status is null or request_record.status = p_status)
    and (p_before_created_at is null
      or (request_record.created_at, request_record.id)
        < (p_before_created_at, p_before_request_id))
  order by request_record.created_at desc, request_record.id desc
  limit p_limit;
end;
$$;

-- FR-24: the client's shared cases with the lawyer's name and latest visible update.
create function public.get_my_shared_cases()
returns table (
  case_id uuid,
  lawyer_user_id uuid,
  lawyer_name text,
  title text,
  court text,
  stage public.case_stage,
  progress_percent smallint,
  hearing_at timestamptz,
  shared_at timestamptz,
  withdrawn_at timestamptz,
  latest_update text,
  latest_update_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    case_share.case_id,
    case_share.lawyer_user_id,
    lawyer.display_name,
    case_share.title,
    case_share.court,
    case_share.stage,
    case_share.progress_percent,
    case_share.hearing_at,
    case_share.shared_at,
    case_share.withdrawn_at,
    latest.body,
    latest.posted_at
  from public.case_shares as case_share
  join public.profiles as lawyer on lawyer.user_id = case_share.lawyer_user_id
  left join lateral (
    select case_update.body, case_update.posted_at
    from public.case_updates as case_update
    where case_update.case_id = case_share.case_id
      and case_update.visible_to_client
    order by case_update.posted_at desc, case_update.id desc
    limit 1
  ) as latest on true
  where case_share.citizen_id = (select auth.uid())
    and (select app_private.has_active_contact_account())
    and (select app_private.has_current_consent())
  order by case_share.shared_at desc, case_share.case_id desc;
$$;

-- Lists only what the caller is still able to withdraw, so the privacy-only
-- withdrawal RPCs stay usable after suspension or a consent change. Returns no
-- case title, request text, phone number or other private field.
create function public.get_my_active_sharing()
returns table (
  sharing_kind text,
  related_id uuid,
  counterpart_name text,
  started_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select 'phone', request_record.id, counterpart.display_name,
    request_record.created_at
  from public.consultation_requests as request_record
  join public.profiles as counterpart
    on counterpart.user_id = case when request_record.citizen_id = (select auth.uid())
      then request_record.lawyer_id else request_record.citizen_id end
  where request_record.status in ('sent', 'accepted')
    and ((request_record.citizen_id = (select auth.uid()) and request_record.citizen_shares_phone)
      or (request_record.lawyer_id = (select auth.uid()) and request_record.lawyer_shares_phone))
  union all
  select 'case', case_share.case_id, client.display_name, case_share.shared_at
  from public.case_shares as case_share
  join public.profiles as client on client.user_id = case_share.citizen_id
  join app_private.account_roles as account_role
    on account_role.user_id = case_share.lawyer_user_id
  join app_private.lawyer_credentials as credentials
    on credentials.lawyer_user_id = case_share.lawyer_user_id
  where case_share.lawyer_user_id = (select auth.uid())
    and case_share.withdrawn_at is null
    and account_role.role = 'lawyer'
    and account_role.is_active
    and credentials.status in ('verified', 'suspended')
  order by 4 desc, 2;
$$;

-- FR-20/21: the lawyer's case list with its consultation link and sharing state.
-- get_my_cases() is unchanged; the app should use this fuller list instead.
create function public.get_my_case_list()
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
  created_at timestamptz,
  closed_at timestamptz,
  accepted_request_id uuid,
  shared_with_name text,
  shared_at timestamptz,
  share_withdrawn_at timestamptz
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
    case_record.created_at,
    case_record.closed_at,
    case_record.accepted_request_id,
    client.display_name,
    case_share.shared_at,
    case_share.withdrawn_at
  from app_private.cases as case_record
  join app_private.case_private as private_record on private_record.case_id = case_record.id
  left join public.case_shares as case_share on case_share.case_id = case_record.id
  left join public.profiles as client on client.user_id = case_share.citizen_id
  where case_record.lawyer_id = (select auth.uid())
    and (select app_private.has_verified_active_lawyer())
  order by case_record.created_at desc, case_record.id desc;
$$;

-- FR-25. Amounts are integer paisa. Months are Asia/Karachi calendar months.
-- Received money is dated by paid_at; every other figure by case creation.
create function public.get_my_earnings(p_period text default 'all')
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_lawyer_id uuid := (select auth.uid());
  v_this_month timestamp := date_trunc('month', now() at time zone 'Asia/Karachi');
  v_from timestamptz;
  v_result jsonb;
begin
  if v_lawyer_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if not app_private.has_verified_active_lawyer() then
    raise exception using errcode = '42501', message = 'Verified active lawyer with current consent required';
  end if;
  if p_period is null or p_period not in ('all', 'month') then
    raise exception using errcode = '22023', message = 'Invalid earnings period';
  end if;
  v_from := case when p_period = 'month'
    then v_this_month at time zone 'Asia/Karachi' else '-infinity'::timestamptz end;

  with mine as (
    select case_record.case_type, case_record.court, case_record.stage,
      case_record.created_at, private_record.fee_amount_paisa as fee,
      private_record.payment_status as payment, private_record.paid_at
    from app_private.cases as case_record
    join app_private.case_private as private_record on private_record.case_id = case_record.id
    where case_record.lawyer_id = v_lawyer_id
  ),
  in_period as (
    select * from mine where mine.created_at >= v_from
  ),
  money as (
    select
      (select coalesce(sum(fee), 0)::bigint from mine
        where payment = 'paid' and paid_at >= v_from) as received,
      (select coalesce(sum(fee), 0)::bigint from in_period
        where payment = 'unpaid') as outstanding
  )
  select jsonb_build_object(
    'period', p_period,
    'currency', 'PKR',
    'received_paisa', money.received,
    'outstanding_paisa', money.outstanding,
    'total_paisa', money.received + money.outstanding,
    'average_fee_paisa', (select coalesce(round(avg(fee)), 0)::bigint
      from in_period where payment <> 'free'),
    'total_cases', (select count(*) from in_period),
    'completed_cases', (select count(*) from in_period where stage = 'closed'),
    'pending_cases', (select count(*) from in_period where stage <> 'closed'),
    'free_cases', (select count(*) from in_period where payment = 'free'),
    'by_type', (select coalesce(jsonb_agg(jsonb_build_object(
        'case_type', grouped.case_type, 'cases', grouped.cases, 'fees_paisa', grouped.fees
      ) order by grouped.cases desc, grouped.case_type), '[]'::jsonb)
      from (select case_type, count(*) as cases, sum(fee)::bigint as fees
        from in_period group by case_type) as grouped),
    'by_court', (select coalesce(jsonb_agg(jsonb_build_object(
        'court', grouped.court, 'cases', grouped.cases
      ) order by grouped.cases desc, grouped.court), '[]'::jsonb)
      from (select court, count(*) as cases from in_period group by court) as grouped),
    -- The chart always covers the latest twelve months, whatever the filter.
    'by_month', (select jsonb_agg(jsonb_build_object(
        'month', to_char(months.month_start, 'YYYY-MM'),
        'received_paisa', (select coalesce(sum(fee), 0)::bigint from mine
          where payment = 'paid'
            and date_trunc('month', paid_at at time zone 'Asia/Karachi') = months.month_start),
        'outstanding_paisa', (select coalesce(sum(fee), 0)::bigint from mine
          where payment = 'unpaid'
            and date_trunc('month', created_at at time zone 'Asia/Karachi') = months.month_start)
      ) order by months.month_start)
      from generate_series(v_this_month - interval '11 months', v_this_month,
        interval '1 month') as months(month_start))
  ) into v_result
  from money;
  return v_result;
end;
$$;

revoke all on function public.get_my_consultation_requests(
  public.consultation_status, integer, timestamptz, uuid) from public, anon;
revoke all on function public.get_my_shared_cases() from public, anon;
revoke all on function public.get_my_active_sharing() from public, anon;
revoke all on function public.get_my_case_list() from public, anon;
revoke all on function public.get_my_earnings(text) from public, anon;
grant execute on function public.get_my_consultation_requests(
  public.consultation_status, integer, timestamptz, uuid) to authenticated;
grant execute on function public.get_my_shared_cases() to authenticated;
grant execute on function public.get_my_active_sharing() to authenticated;
grant execute on function public.get_my_case_list() to authenticated;
grant execute on function public.get_my_earnings(text) to authenticated;
