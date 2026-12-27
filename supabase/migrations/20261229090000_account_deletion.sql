-- Deleting an account (owner decisions of job 9).
--
-- A person can delete their own account. The only administrator cannot.
-- What stays is kept without them: wherever a record of somebody else still
-- needs an id, it gets a random one that belongs to nobody.
--
-- Tests: account_deletion_test.sql. To take it out again:
-- supabase/undo/account_deletion.sql.

-- Records that outlive an account may point at an id without an account.
alter table public.consultation_requests drop constraint consultation_requests_lawyer_id_fkey;
alter table public.case_shares drop constraint case_shares_case_identity_fk;
alter table public.case_updates drop constraint case_updates_assigned_lawyer_fk;
alter table public.reports
  drop constraint reports_reporter_id_fkey,
  drop constraint reports_lawyer_id_fkey,
  drop constraint reports_reviewed_by_fkey;
alter table app_private.audit_events drop constraint audit_events_actor_id_fkey;
alter table app_private.lawyer_credentials drop constraint lawyer_credentials_reviewed_by_fkey;

-- The random ids, and when. Nothing here says who it was.
create table app_private.departed_accounts (
  id uuid primary key,
  left_at timestamptz not null default now()
);

-- Only for a lawyer who was suspended when they left.
create table app_private.departed_suspensions (
  id uuid primary key references app_private.departed_accounts (id) on delete cascade,
  bar_council text not null,
  submitted_license text not null,
  reason text not null,
  suspended_at timestamptz not null
);
create index departed_suspensions_license_idx
  on app_private.departed_suspensions (lower(btrim(submitted_license)));

alter table app_private.departed_accounts enable row level security;
alter table app_private.departed_suspensions enable row level security;
revoke all on table app_private.departed_accounts from public, anon, authenticated;
revoke all on table app_private.departed_suspensions from public, anon, authenticated;

-- What is kept after an account is gone is cleared after two years. It runs
-- whenever an account is deleted or an administrator opens the applications.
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
  select array_agg(report.id::text) into v_reports
  from public.reports as report
  where report.reporter_id = any (v_old) or report.lawyer_id = any (v_old);
  delete from public.reports as report
  where report.id::text = any (v_reports);
  delete from app_private.audit_events as event
  where event.actor_id = any (v_old)
    or (event.target_type = 'lawyer' and event.target_id = any (v_old::text[]))
    or (event.target_type = 'report' and event.target_id = any (v_reports));
  delete from app_private.departed_accounts as departed
  where departed.id = any (v_old);
end;
$$;

revoke all on function app_private.purge_departed_records()
  from public, anon, authenticated;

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

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- Waiting applications whose licence number belonged to a lawyer who was
-- suspended and then deleted the account.
create or replace function public.admin_get_former_suspensions()
returns table (
  lawyer_user_id uuid,
  bar_council text,
  reason text,
  suspended_at timestamptz,
  left_at timestamptz
)
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  if not app_private.has_active_role('admin')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active administrator with current consent required';
  end if;
  perform app_private.purge_departed_records();

  return query
  select credentials.lawyer_user_id, former.bar_council, former.reason,
    former.suspended_at, departed.left_at
  from app_private.lawyer_credentials as credentials
  join app_private.departed_suspensions as former
    on lower(btrim(former.submitted_license)) = lower(btrim(credentials.submitted_license))
  join app_private.departed_accounts as departed on departed.id = former.id
  where credentials.status = 'pending'
  order by departed.left_at desc;
end;
$$;

revoke all on function public.admin_get_former_suspensions() from public, anon;
grant execute on function public.admin_get_former_suspensions() to authenticated;
