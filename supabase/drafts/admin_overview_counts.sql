-- DRAFT, not applied to any database. It is not a migration: `supabase db push`
-- reads supabase/migrations only. To use it, review it, copy it into a new
-- migration and run admin_overview_counts_test.sql on a local database.
--
-- The figures on Admin Overview (FR-37). Only an active administrator with
-- current consent may call it. It returns counts only: no names, no text of a
-- question, report or request, and no ids.

create or replace function public.admin_get_overview_counts()
returns table (
  open_reports bigint,
  verified_lawyers bigint,
  -- [{"city": "Peshawar", "lawyers": 9}, ...], the most lawyers first. A null
  -- city stands for the lawyers who gave none, so the list adds up to
  -- verified_lawyers.
  verified_lawyers_by_city jsonb,
  -- Saved questions. A question the citizen has deleted is no longer counted.
  questions_asked bigint,
  questions_this_week bigint,
  -- {"sent": 24, "accepted": 61, ...}, with a zero for a status without any.
  requests_by_status jsonb
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  -- A week starts on Monday at midnight in Pakistan.
  v_week_start timestamptz :=
    date_trunc('week', now() at time zone 'Asia/Karachi') at time zone 'Asia/Karachi';
begin
  if not app_private.has_active_role('admin')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active administrator with current consent required';
  end if;

  return query
  with verified as (
    -- One spelling for "Peshawar", "peshawar" and " Peshawar ".
    select nullif(initcap(btrim(profile.city)), '') as city
    from app_private.lawyer_credentials as credentials
    join app_private.account_roles as account_role
      on account_role.user_id = credentials.lawyer_user_id
    left join public.lawyer_public_profiles as profile
      on profile.user_id = credentials.lawyer_user_id
    where credentials.status = 'verified'
      and account_role.role = 'lawyer'
      and account_role.is_active
  ),
  by_city as (
    select verified.city, count(*) as lawyers
    from verified
    group by verified.city
  ),
  by_status as (
    select status.name::text as name, count(request.id) as requests
    from unnest(enum_range(null::public.consultation_status)) as status (name)
    left join public.consultation_requests as request
      on request.status = status.name
    group by status.name
  )
  select
    (select count(*) from public.reports as report where report.status = 'open'),
    (select count(*) from verified),
    (select coalesce(
       jsonb_agg(
         jsonb_build_object('city', by_city.city, 'lawyers', by_city.lawyers)
         order by by_city.lawyers desc, by_city.city nulls last
       ),
       '[]'::jsonb
     ) from by_city),
    (select count(*) from public.question_history),
    (select count(*) from public.question_history as question
     where question.created_at >= v_week_start),
    (select jsonb_object_agg(by_status.name, by_status.requests) from by_status);
end;
$$;

revoke all on function public.admin_get_overview_counts() from public, anon;
grant execute on function public.admin_get_overview_counts() to authenticated;
