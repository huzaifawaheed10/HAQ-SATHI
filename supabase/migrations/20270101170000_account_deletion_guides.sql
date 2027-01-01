-- Permanent self-service account deletion, and reviewed emergency guidance.

-- A report can outlive its reporter. The lawyer link stays mandatory.
alter table public.reports alter column reporter_id drop not null;

-- Kept only when a suspended or reported lawyer deletes their account, so the
-- same license cannot quietly re-register. No name, contact or case data.
create table app_private.closed_lawyer_records (
  id uuid primary key default gen_random_uuid(),
  license_number text not null,
  bar_council text not null,
  was_suspended boolean not null,
  undismissed_reports integer not null check (undismissed_reports >= 0),
  closed_at timestamptz not null default now()
);
create index closed_lawyer_records_license_idx
  on app_private.closed_lawyer_records (lower(license_number));
alter table app_private.closed_lawyer_records enable row level security;
revoke all on table app_private.closed_lawyer_records from public, anon, authenticated;

-- Irreversible. Available without current consent and while suspended, because
-- nobody should have to accept new terms in order to leave.
create function public.delete_my_account(p_confirmation text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_role app_private.account_role;
  v_credentials app_private.lawyer_credentials%rowtype;
  v_reports integer;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if p_confirmation is distinct from 'DELETE' then
    raise exception using errcode = '22023', message = 'Deletion must be confirmed';
  end if;

  -- Same credentials -> account-role lock order as the lawyer workflows.
  select * into v_credentials
  from app_private.lawyer_credentials as credentials
  where credentials.lawyer_user_id = v_user_id
  for update;
  select account_role.role into v_role
  from app_private.account_roles as account_role
  where account_role.user_id = v_user_id
  for update;
  if not found then
    raise exception using errcode = '55000', message = 'Account not found';
  end if;
  -- Administrators carry the audit trail; they are removed manually.
  if v_role = 'admin'
     or exists (select 1 from public.reports where reviewed_by = v_user_id)
     or exists (select 1 from app_private.lawyer_credentials where reviewed_by = v_user_id) then
    raise exception using errcode = '42501', message = 'Administrator accounts are removed manually';
  end if;

  if v_credentials.lawyer_user_id is not null then
    select count(*) into v_reports
    from public.reports as report
    where report.lawyer_id = v_user_id and report.status <> 'dismissed';
    if v_credentials.status = 'suspended' or v_reports > 0 then
      insert into app_private.closed_lawyer_records (
        license_number, bar_council, was_suspended, undismissed_reports
      ) values (
        v_credentials.submitted_license, v_credentials.bar_council,
        v_credentials.status = 'suspended', v_reports
      );
    end if;
    insert into public.notifications (recipient_id, kind, related_id)
    select request_record.citizen_id, 'consultation_cancelled', request_record.id
    from public.consultation_requests as request_record
    where request_record.lawyer_id = v_user_id
      and request_record.status in ('sent', 'accepted');
  end if;

  -- The person's own cases as a lawyer, then their link to other lawyers' cases.
  -- Another lawyer's private record survives without that link.
  delete from public.case_updates where lawyer_user_id = v_user_id;
  delete from public.case_shares where v_user_id in (lawyer_user_id, citizen_id);
  delete from app_private.case_private as private_record
  using app_private.cases as case_record
  where case_record.id = private_record.case_id and case_record.lawyer_id = v_user_id;
  delete from app_private.cases where lawyer_id = v_user_id;
  update app_private.cases
  set accepted_request_id = null, selected_citizen_id = null
  where selected_citizen_id = v_user_id;

  delete from public.request_articles as article
  using public.consultation_requests as request_record
  where request_record.id = article.request_id
    and v_user_id in (request_record.citizen_id, request_record.lawyer_id);
  delete from public.consultation_requests where v_user_id in (citizen_id, lawyer_id);

  delete from public.reports where lawyer_id = v_user_id;
  update public.reports
  set reporter_id = null,
      -- An open report still needs its details to be investigated.
      details = case when status = 'open' then details else null end
  where reporter_id = v_user_id;

  delete from public.notifications where recipient_id = v_user_id;
  delete from public.question_history where citizen_id = v_user_id;
  delete from public.lawyer_public_profiles where user_id = v_user_id;
  delete from app_private.lawyer_credentials where lawyer_user_id = v_user_id;
  update app_private.audit_events set actor_id = null where actor_id = v_user_id;
  delete from public.consent_acceptances where user_id = v_user_id;
  delete from app_private.user_contacts where user_id = v_user_id;
  delete from public.profiles where user_id = v_user_id;
  delete from app_private.account_roles where user_id = v_user_id;
  delete from auth.users where id = v_user_id;
end;
$$;

-- Lets a reviewer see that an applicant's license was previously closed.
create function public.admin_get_prior_closures(p_lawyer_user_id uuid)
returns table (closed_at timestamptz, was_suspended boolean, undismissed_reports integer)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app_private.require_admin();
  return query
  select closed.closed_at, closed.was_suspended, closed.undismissed_reports
  from app_private.closed_lawyer_records as closed
  join app_private.lawyer_credentials as credentials
    on lower(btrim(credentials.submitted_license)) = lower(closed.license_number)
  where credentials.lawyer_user_id = p_lawyer_user_id
  order by closed.closed_at desc;
end;
$$;

-- Emergency guidance is legal content: it is public only after a named review.
create table public.guide_versions (
  guide_key text not null check (guide_key in ('arrest')),
  version integer not null check (version > 0),
  content_en jsonb not null check (jsonb_typeof(content_en -> 'sections') is not distinct from 'array'),
  content_ur jsonb not null check (jsonb_typeof(content_ur -> 'sections') is not distinct from 'array'),
  status public.content_status not null default 'draft',
  reviewer_name text,
  reviewed_at timestamptz,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  primary key (guide_key, version),
  constraint guide_versions_publication_review check (
    status <> 'published'
    or (char_length(btrim(coalesce(reviewer_name, ''))) > 0
      and reviewed_at is not null and published_at is not null)
  )
);
create unique index guide_versions_one_published_idx
  on public.guide_versions (guide_key) where status = 'published';
alter table public.guide_versions enable row level security;
create policy guide_versions_read_anon on public.guide_versions
  for select to anon using (status = 'published');
create policy guide_versions_read_authenticated on public.guide_versions
  for select to authenticated using (
    status = 'published'
    or ((select app_private.has_active_role('admin'))
      and (select app_private.has_current_consent()))
  );
revoke all on table public.guide_versions from public, anon, authenticated;
grant select on table public.guide_versions to anon, authenticated;

create function public.admin_save_guide(
  p_guide_key text, p_content_en jsonb, p_content_ur jsonb
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := app_private.require_admin();
  v_version integer;
begin
  if p_guide_key is distinct from 'arrest'
     or jsonb_typeof(p_content_en -> 'sections') is distinct from 'array'
     or jsonb_typeof(p_content_ur -> 'sections') is distinct from 'array'
     or octet_length(p_content_en::text) > 20000
     or octet_length(p_content_ur::text) > 40000 then
    raise exception using errcode = '22023', message = 'Invalid guide content';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('haqsathi.guide.' || p_guide_key, 0));
  select coalesce(max(guide.version), 0) + 1 into v_version
  from public.guide_versions as guide where guide.guide_key = p_guide_key;
  insert into public.guide_versions (guide_key, version, content_en, content_ur)
  values (p_guide_key, v_version, p_content_en, p_content_ur);
  insert into app_private.audit_events (actor_id, action, target_type, target_id)
  values (v_actor_id, 'guide_draft_saved', 'guide', p_guide_key || ':' || v_version);
  return v_version;
end;
$$;

create function public.admin_publish_guide(
  p_guide_key text, p_version integer, p_reviewer_name text, p_reviewed_on date
)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := app_private.require_admin();
  v_now timestamptz := now();
begin
  if char_length(btrim(coalesce(p_reviewer_name, ''))) not between 1 and 160
     or p_reviewed_on is null
     or p_reviewed_on > (v_now at time zone 'Asia/Karachi')::date then
    raise exception using errcode = '22023', message = 'A reviewer name and review date are required';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('haqsathi.guide.' || p_guide_key, 0));
  update public.guide_versions set status = 'withdrawn'
  where guide_key = p_guide_key and status = 'published' and version <> p_version;
  update public.guide_versions
  set status = 'published', reviewer_name = btrim(p_reviewer_name),
      reviewed_at = p_reviewed_on::timestamp at time zone 'Asia/Karachi', published_at = v_now
  where guide_key = p_guide_key and version = p_version and status = 'draft';
  if not found then
    raise exception using errcode = '55000', message = 'Draft guide version not found';
  end if;
  insert into app_private.audit_events (actor_id, action, target_type, target_id)
  values (v_actor_id, 'guide_published', 'guide', p_guide_key || ':' || p_version);
  return v_now;
end;
$$;

revoke all on function public.delete_my_account(text) from public, anon;
revoke all on function public.admin_get_prior_closures(uuid) from public, anon;
revoke all on function public.admin_save_guide(text, jsonb, jsonb) from public, anon;
revoke all on function public.admin_publish_guide(text, integer, text, date) from public, anon;
grant execute on function public.delete_my_account(text) to authenticated;
grant execute on function public.admin_get_prior_closures(uuid) to authenticated;
grant execute on function public.admin_save_guide(text, jsonb, jsonb) to authenticated;
grant execute on function public.admin_publish_guide(text, integer, text, date) to authenticated;
