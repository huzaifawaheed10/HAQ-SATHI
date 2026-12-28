-- Terms of use, reporting a citizen, blocking and a daily clean-up (owner
-- decisions of job 11).
--
-- 1. Sending a request, sharing with a client and reporting need the terms of
--    use to be accepted.
-- 2. A lawyer can report a citizen. An administrator dismisses the report, or
--    suspends the account and can reinstate it.
-- 3. Citizens and lawyers can block each other.
-- 4. What is kept after an account is gone is erased every day once it is two
--    years old.
--
-- Codes the app tells apart: PT428 terms not accepted, PT403 blocked, PT409
-- already reported.
--
-- Tests: terms_reports_blocks_test.sql. To take it out again:
-- supabase/undo/terms_reports_blocks.sql.

-- 1. Terms of use ------------------------------------------------------------

create function app_private.current_terms_version()
returns text
language sql
immutable
set search_path = ''
as $$
  select 'terms-v1'::text;
$$;

create table public.terms_acceptances (
  user_id uuid not null references auth.users (id) on delete cascade,
  terms_version text not null,
  accepted_at timestamptz not null default now(),
  primary key (user_id, terms_version)
);
alter table public.terms_acceptances enable row level security;
revoke all on table public.terms_acceptances from public, anon, authenticated;
grant select on table public.terms_acceptances to authenticated;
create policy terms_acceptances_select_own on public.terms_acceptances
  for select to authenticated
  using (user_id = (select auth.uid()));

create function public.record_terms_acceptance(p_terms_version text)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_accepted_at timestamptz;
begin
  if not app_private.has_active_app_account() then
    raise exception using errcode = '42501', message = 'Active account required';
  end if;
  if p_terms_version is distinct from app_private.current_terms_version() then
    raise exception using errcode = '22023', message = 'Unknown terms version';
  end if;
  insert into public.terms_acceptances (user_id, terms_version)
  values ((select auth.uid()), p_terms_version)
  on conflict do nothing;
  select acceptance.accepted_at into v_accepted_at
  from public.terms_acceptances as acceptance
  where acceptance.user_id = (select auth.uid())
    and acceptance.terms_version = p_terms_version;
  return v_accepted_at;
end;
$$;

create function public.has_accepted_terms()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.terms_acceptances as acceptance
    where acceptance.user_id = (select auth.uid())
      and acceptance.terms_version = app_private.current_terms_version()
  );
$$;

-- Rows written by the owner of the database, with nobody signed in, are not
-- checked. The triggers run after the insert, so that something sent again with
-- the key of one that arrived is still confirmed.
create function app_private.require_terms()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is not null and not public.has_accepted_terms() then
    raise exception using errcode = 'PT428', message = 'Accept the terms of use first';
  end if;
  return null;
end;
$$;

-- 2. Blocks ------------------------------------------------------------------

create table public.blocks (
  blocker_id uuid not null references auth.users (id) on delete cascade,
  blocked_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint blocks_distinct check (blocker_id <> blocked_id)
);
create index blocks_blocked_idx on public.blocks (blocked_id);
alter table public.blocks enable row level security;
revoke all on table public.blocks from public, anon, authenticated;
grant select on table public.blocks to authenticated;
-- Only the person who blocked sees it: the other one is not told.
create policy blocks_select_own on public.blocks
  for select to authenticated
  using (blocker_id = (select auth.uid()));

create function app_private.blocked_between(p_one uuid, p_other uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.blocks as block_record
    where (block_record.blocker_id = p_one and block_record.blocked_id = p_other)
       or (block_record.blocker_id = p_other and block_record.blocked_id = p_one)
  );
$$;

create function app_private.i_blocked(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.blocks as block_record
    where block_record.blocker_id = (select auth.uid())
      and block_record.blocked_id = p_user_id
  );
$$;

-- A blocked lawyer leaves the list of the person who blocked them.
create policy lawyer_public_profiles_hide_blocked on public.lawyer_public_profiles
  as restrictive
  for select to authenticated
  using (
    user_id = (select auth.uid())
    or not app_private.i_blocked(user_id)
  );

create function app_private.check_block_on_request()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is not null
     and app_private.blocked_between(new.citizen_id, new.lawyer_id) then
    raise exception using errcode = 'PT403', message = 'This cannot be sent';
  end if;
  return null;
end;
$$;

create function app_private.check_block_on_phone_sharing()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if ((new.citizen_shares_phone and not old.citizen_shares_phone)
      or (new.lawyer_shares_phone and not old.lawyer_shares_phone))
     and app_private.blocked_between(new.citizen_id, new.lawyer_id) then
    raise exception using errcode = 'PT403', message = 'This cannot be shared';
  end if;
  return new;
end;
$$;

-- Nothing new is shared with a client across a block. What was shared stays.
create function app_private.check_block_on_case_share()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_citizen_id uuid;
begin
  select share.citizen_id into v_citizen_id
  from public.case_shares as share
  where share.case_id = new.case_id;
  if (select auth.uid()) is not null
     and app_private.blocked_between(v_citizen_id, new.lawyer_user_id) then
    raise exception using errcode = 'PT403', message = 'This cannot be shared';
  end if;
  return null;
end;
$$;

create trigger consultation_requests_blocked
  after insert on public.consultation_requests
  for each row execute function app_private.check_block_on_request();
create trigger consultation_requests_blocked_phone
  before update of citizen_shares_phone, lawyer_shares_phone
  on public.consultation_requests
  for each row execute function app_private.check_block_on_phone_sharing();
create trigger consultation_requests_terms
  after insert on public.consultation_requests
  for each row execute function app_private.require_terms();
create trigger case_shares_blocked
  after insert on public.case_shares
  for each row execute function app_private.check_block_on_case_share();
create trigger case_shares_terms
  after insert on public.case_shares
  for each row execute function app_private.require_terms();
create trigger case_updates_blocked
  after insert on public.case_updates
  for each row when (new.visible_to_client)
  execute function app_private.check_block_on_case_share();
create trigger case_updates_terms
  after insert on public.case_updates
  for each row when (new.visible_to_client)
  execute function app_private.require_terms();
create trigger reports_terms
  after insert on public.reports
  for each row execute function app_private.require_terms();

-- The other person is named by a request, a case or a lawyer's profile, never
-- by their own id.
create function public.block_person(
  p_request_id uuid default null,
  p_case_id uuid default null,
  p_lawyer_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_other uuid;
begin
  if v_actor_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if num_nonnulls(p_request_id, p_case_id, p_lawyer_id) <> 1 then
    raise exception using errcode = '22023', message = 'Name one request, case or lawyer';
  end if;

  if p_request_id is not null then
    select case when request_record.citizen_id = v_actor_id
        then request_record.lawyer_id else request_record.citizen_id end
    into v_other
    from public.consultation_requests as request_record
    where request_record.id = p_request_id
      and v_actor_id in (request_record.citizen_id, request_record.lawyer_id);
  elsif p_case_id is not null then
    select case_record.selected_citizen_id into v_other
    from app_private.cases as case_record
    where case_record.id = p_case_id
      and case_record.lawyer_id = v_actor_id;
    if v_other is null then
      select share.lawyer_user_id into v_other
      from public.case_shares as share
      where share.case_id = p_case_id
        and share.citizen_id = v_actor_id;
    end if;
  elsif app_private.is_publicly_visible_lawyer(p_lawyer_id) then
    v_other := p_lawyer_id;
  end if;
  if v_other is null or v_other = v_actor_id
     or not exists (select 1 from auth.users as account where account.id = v_other) then
    raise exception using errcode = '42501', message = 'There is nobody to block here';
  end if;

  insert into public.blocks (blocker_id, blocked_id)
  values (v_actor_id, v_other)
  on conflict do nothing;

  -- The same order of locks as in the other changes to requests.
  perform 1
  from public.consultation_requests as request_record
  where (request_record.citizen_id = v_actor_id and request_record.lawyer_id = v_other)
     or (request_record.citizen_id = v_other and request_record.lawyer_id = v_actor_id)
  order by request_record.id
  for update;

  -- No number stays shared between the two.
  update public.consultation_requests
  set citizen_phone_share_withdrawn_at =
        case when citizen_shares_phone then now() else citizen_phone_share_withdrawn_at end,
      citizen_shares_phone = false,
      lawyer_phone_share_withdrawn_at =
        case when lawyer_shares_phone then now() else lawyer_phone_share_withdrawn_at end,
      lawyer_shares_phone = false
  where ((citizen_id = v_actor_id and lawyer_id = v_other)
      or (citizen_id = v_other and lawyer_id = v_actor_id))
    and (citizen_shares_phone or lawyer_shares_phone);

  -- Open requests end, without a notice.
  update public.consultation_requests as request_record
  set status = 'cancelled', decided_at = now()
  where ((request_record.citizen_id = v_actor_id and request_record.lawyer_id = v_other)
      or (request_record.citizen_id = v_other and request_record.lawyer_id = v_actor_id))
    and (request_record.status = 'sent'
      or (request_record.status = 'accepted' and not exists (
        select 1
        from app_private.cases as case_record
        where case_record.accepted_request_id = request_record.id
      )));
  return v_other;
end;
$$;

create function public.unblock_person(p_user_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.blocks
  where blocker_id = (select auth.uid()) and blocked_id = p_user_id;
$$;

create function public.get_my_blocks()
returns table (user_id uuid, display_name text, blocked_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select block_record.blocked_id,
    coalesce(lawyer.display_name, profile.display_name),
    block_record.created_at
  from public.blocks as block_record
  left join public.lawyer_public_profiles as lawyer
    on lawyer.user_id = block_record.blocked_id
  left join public.profiles as profile
    on profile.user_id = block_record.blocked_id
  where block_record.blocker_id = (select auth.uid())
  order by block_record.created_at desc;
$$;

-- 3. Reports about citizens ---------------------------------------------------

-- Without links to auth.users, as the other reports: a report stays for two
-- years after an account is gone.
create table public.citizen_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null,
  citizen_id uuid not null,
  reason text not null check (char_length(btrim(reason)) between 1 and 120),
  details text check (details is null or char_length(details) <= 4000),
  status public.report_status not null default 'open',
  resolution_reason text,
  reviewed_by uuid,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  constraint citizen_reports_resolution_state check (
    (status = 'open' and resolution_reason is null and reviewed_by is null and reviewed_at is null)
    or (status in ('dismissed', 'action_taken') and reviewed_by is not null
      and reviewed_at is not null and char_length(btrim(coalesce(resolution_reason, ''))) > 0)
  )
);
create unique index citizen_reports_one_open
  on public.citizen_reports (reporter_id, citizen_id) where status = 'open';
create index citizen_reports_citizen_idx on public.citizen_reports (citizen_id);
alter table public.citizen_reports enable row level security;
-- Read and written through the functions below only.
revoke all on table public.citizen_reports from public, anon, authenticated;

create trigger citizen_reports_terms
  after insert on public.citizen_reports
  for each row execute function app_private.require_terms();

create table app_private.citizen_suspensions (
  user_id uuid primary key references auth.users (id) on delete cascade,
  reason text not null check (char_length(btrim(reason)) between 1 and 1000),
  suspended_at timestamptz not null default now()
);
alter table app_private.citizen_suspensions enable row level security;
revoke all on table app_private.citizen_suspensions from public, anon, authenticated;

create function public.report_citizen(
  p_reason text,
  p_details text default null,
  p_request_id uuid default null,
  p_case_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_citizen_id uuid;
  v_report_id uuid;
begin
  if not app_private.has_verified_active_lawyer() then
    raise exception using errcode = '42501', message = 'Verified active lawyer with current consent required';
  end if;
  if num_nonnulls(p_request_id, p_case_id) <> 1
     or char_length(btrim(coalesce(p_reason, ''))) not between 1 and 120
     or char_length(coalesce(p_details, '')) > 4000 then
    raise exception using errcode = '22023', message = 'Invalid report';
  end if;
  if p_request_id is not null then
    select request_record.citizen_id into v_citizen_id
    from public.consultation_requests as request_record
    where request_record.id = p_request_id
      and request_record.lawyer_id = v_actor_id;
  else
    select case_record.selected_citizen_id into v_citizen_id
    from app_private.cases as case_record
    where case_record.id = p_case_id
      and case_record.lawyer_id = v_actor_id;
  end if;
  if v_citizen_id is null then
    raise exception using errcode = '42501', message = 'There is nobody to report here';
  end if;
  begin
    insert into public.citizen_reports (reporter_id, citizen_id, reason, details)
    values (v_actor_id, v_citizen_id, btrim(p_reason), nullif(btrim(coalesce(p_details, '')), ''))
    returning id into v_report_id;
  exception when unique_violation then
    raise exception using errcode = 'PT409', message = 'You already reported this person';
  end;
  return v_report_id;
end;
$$;

create function public.admin_get_citizen_reports()
returns table (
  id uuid, citizen_name text, lawyer_name text, reason text, details text,
  status public.report_status, resolution_reason text, created_at timestamptz
)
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
  select report.id, citizen.display_name, lawyer.display_name, report.reason,
    report.details, report.status, report.resolution_reason, report.created_at
  from public.citizen_reports as report
  left join public.profiles as citizen on citizen.user_id = report.citizen_id
  left join public.profiles as lawyer on lawyer.user_id = report.reporter_id
  order by (report.status = 'open') desc, report.created_at desc, report.id
  limit 100;
end;
$$;

create function public.admin_resolve_citizen_report(
  p_report_id uuid,
  p_decision text,
  p_reason text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_report public.citizen_reports%rowtype;
  v_role app_private.account_role;
  v_request record;
begin
  if not (app_private.has_active_role('admin') and app_private.has_current_consent()) then
    raise exception using errcode = '42501', message = 'Administrator required';
  end if;
  if p_decision is null or p_decision not in ('dismiss', 'suspend')
     or char_length(btrim(coalesce(p_reason, ''))) not between 1 and 1000 then
    raise exception using errcode = '22023', message = 'Invalid report resolution';
  end if;
  select report.* into v_report
  from public.citizen_reports as report
  where report.id = p_report_id
  for update;
  if not found or v_report.status <> 'open' then
    raise exception using errcode = '55000', message = 'Report is not open';
  end if;

  if p_decision = 'suspend' then
    select account_role.role into v_role
    from app_private.account_roles as account_role
    where account_role.user_id = v_report.citizen_id
    for update;
    if v_role is distinct from 'citizen' then
      raise exception using errcode = '55000', message = 'This account is not a citizen any more';
    end if;
    insert into app_private.citizen_suspensions (user_id, reason)
    values (v_report.citizen_id, btrim(p_reason))
    on conflict (user_id) do nothing;
    update app_private.account_roles
    set is_active = false
    where user_id = v_report.citizen_id;
    -- Their open requests end and no number stays shared, as when a lawyer is
    -- suspended. Lifting the suspension does not bring these back.
    for v_request in
      select request_record.id, request_record.lawyer_id, request_record.status
      from public.consultation_requests as request_record
      where request_record.citizen_id = v_report.citizen_id
      order by request_record.id
      for update
    loop
      update public.consultation_requests
      set citizen_phone_share_withdrawn_at =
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
        values (v_request.lawyer_id, 'consultation_cancelled', v_request.id);
      end if;
    end loop;
    insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
    values (v_actor_id, 'citizen_suspended', 'citizen', v_report.citizen_id::text, btrim(p_reason));
  end if;

  update public.citizen_reports
  set status = case when p_decision = 'dismiss' then 'dismissed'::public.report_status
        else 'action_taken'::public.report_status end,
      resolution_reason = btrim(p_reason),
      reviewed_by = v_actor_id,
      reviewed_at = now()
  where id = p_report_id;
  if p_decision = 'dismiss' then
    insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
    values (v_actor_id, 'report_dismissed', 'citizen_report', p_report_id::text, btrim(p_reason));
  end if;
end;
$$;

create function public.admin_get_suspended_citizens()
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

create function public.admin_reinstate_citizen(p_citizen_id uuid, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not (app_private.has_active_role('admin') and app_private.has_current_consent()) then
    raise exception using errcode = '42501', message = 'Administrator required';
  end if;
  if char_length(btrim(coalesce(p_reason, ''))) not between 1 and 1000 then
    raise exception using errcode = '22023', message = 'A reason is required';
  end if;
  delete from app_private.citizen_suspensions where user_id = p_citizen_id;
  if not found then
    raise exception using errcode = '55000', message = 'This account is not suspended';
  end if;
  update app_private.account_roles set is_active = true where user_id = p_citizen_id;
  insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
  values ((select auth.uid()), 'citizen_reinstated', 'citizen', p_citizen_id::text, btrim(p_reason));
end;
$$;

-- What the suspended person is shown. A switched-off account may call it.
create function public.get_my_suspension_reason()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select suspension.reason
  from app_private.citizen_suspensions as suspension
  where suspension.user_id = (select auth.uid());
$$;

-- When an account is deleted, what stays about it loses the link to the person.
create function app_private.forget_in_citizen_reports()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_gone uuid := pg_catalog.gen_random_uuid();
begin
  if not exists (
    select 1
    from public.citizen_reports as report
    where old.id in (report.reporter_id, report.citizen_id, report.reviewed_by)
  ) and not exists (
    select 1
    from app_private.audit_events as event
    where event.target_type = 'citizen' and event.target_id = old.id::text
  ) then
    return old;
  end if;
  insert into app_private.departed_accounts (id) values (v_gone);
  update public.citizen_reports set reporter_id = v_gone where reporter_id = old.id;
  update public.citizen_reports set citizen_id = v_gone where citizen_id = old.id;
  update public.citizen_reports set reviewed_by = v_gone where reviewed_by = old.id;
  update app_private.audit_events set target_id = v_gone::text
  where target_type = 'citizen' and target_id = old.id::text;
  return old;
end;
$$;
create trigger on_auth_user_deleted_haqsathi
  before delete on auth.users
  for each row execute function app_private.forget_in_citizen_reports();

-- 4. Two years, every day -----------------------------------------------------

create or replace function app_private.purge_departed_records()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_old uuid[];
  v_reports text[];
begin
  select array_agg(departed.id) into v_old
  from app_private.departed_accounts as departed
  where departed.left_at < now() - interval '2 years';
  if v_old is null then
    return;
  end if;

  -- A report goes when its writer or its subject left, not its reviewer.
  select array_agg(found_report.id) into v_reports
  from (
    select report.id::text as id
    from public.reports as report
    where report.reporter_id = any (v_old) or report.lawyer_id = any (v_old)
    union all
    select report.id::text
    from public.citizen_reports as report
    where report.reporter_id = any (v_old) or report.citizen_id = any (v_old)
  ) as found_report;
  delete from public.reports as report where report.id::text = any (v_reports);
  delete from public.citizen_reports as report where report.id::text = any (v_reports);
  delete from app_private.audit_events as event
  where event.actor_id = any (v_old)
    or (event.target_type in ('lawyer', 'citizen') and event.target_id = any (v_old::text[]))
    or (event.target_type in ('report', 'citizen_report') and event.target_id = any (v_reports));
  delete from app_private.departed_accounts as departed
  where departed.id = any (v_old);
end;
$$;

create extension if not exists pg_cron with schema pg_catalog;
-- 02:17 in Pakistan.
select cron.schedule(
  'haqsathi-erase-old-records',
  '17 21 * * *',
  'select app_private.purge_departed_records()'
);

-- Grants ----------------------------------------------------------------------

revoke all on function
  app_private.current_terms_version(),
  app_private.require_terms(),
  app_private.blocked_between(uuid, uuid),
  app_private.i_blocked(uuid),
  app_private.check_block_on_request(),
  app_private.check_block_on_phone_sharing(),
  app_private.check_block_on_case_share(),
  app_private.forget_in_citizen_reports()
from public, anon, authenticated;
-- The list of lawyers asks this for each row.
grant execute on function app_private.i_blocked(uuid) to authenticated;

revoke all on function
  public.record_terms_acceptance(text),
  public.has_accepted_terms(),
  public.block_person(uuid, uuid, uuid),
  public.unblock_person(uuid),
  public.get_my_blocks(),
  public.report_citizen(text, text, uuid, uuid),
  public.admin_get_citizen_reports(),
  public.admin_resolve_citizen_report(uuid, text, text),
  public.admin_get_suspended_citizens(),
  public.admin_reinstate_citizen(uuid, text),
  public.get_my_suspension_reason()
from public, anon;
grant execute on function
  public.record_terms_acceptance(text),
  public.has_accepted_terms(),
  public.block_person(uuid, uuid, uuid),
  public.unblock_person(uuid),
  public.get_my_blocks(),
  public.report_citizen(text, text, uuid, uuid),
  public.admin_get_citizen_reports(),
  public.admin_resolve_citizen_report(uuid, text, text),
  public.admin_get_suspended_citizens(),
  public.admin_reinstate_citizen(uuid, text),
  public.get_my_suspension_reason()
to authenticated;
