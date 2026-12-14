-- Narrow, owner-checked functions and explicit grants/RLS for HaqSathi.
-- Every SECURITY DEFINER routine fixes search_path and qualifies object names.

create or replace function app_private.has_active_role(p_role text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from app_private.account_roles as account_role
    where account_role.user_id = (select auth.uid())
      and account_role.role::text = p_role
      and account_role.is_active
  );
$$;

create or replace function app_private.can_edit_own_lawyer_profile()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from app_private.lawyer_credentials as credentials
    where credentials.lawyer_user_id = (select auth.uid())
      and credentials.status in ('pending', 'verified')
  );
$$;

create or replace function app_private.owns_case(p_case_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from app_private.cases as case_record
    where case_record.id = p_case_id
      and case_record.lawyer_id = (select auth.uid())
  );
$$;

create or replace function app_private.can_read_case_update(
  p_case_id uuid,
  p_lawyer_user_id uuid,
  p_visible_to_client boolean
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_lawyer_user_id = (select auth.uid())
    or (
      p_visible_to_client
      and exists (
        select 1
        from public.case_shares as case_share
        where case_share.case_id = p_case_id
          and case_share.citizen_id = (select auth.uid())
      )
    );
$$;

create or replace function app_private.is_verified_active_lawyer(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from app_private.account_roles as account_role
    join app_private.lawyer_credentials as credentials
      on credentials.lawyer_user_id = account_role.user_id
    where account_role.user_id = p_user_id
      and account_role.role = 'lawyer'
      and account_role.is_active
      and credentials.status = 'verified'
  );
$$;

create or replace function app_private.is_active_contact_account(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from app_private.account_roles as account_role
    where account_role.user_id = p_user_id
      and account_role.is_active
      and (
        account_role.role = 'citizen'
        or (
          account_role.role = 'lawyer'
          and exists (
            select 1 from app_private.lawyer_credentials as credentials
            where credentials.lawyer_user_id = p_user_id
              and credentials.status = 'verified'
          )
        )
      )
  );
$$;

create or replace function app_private.bootstrap_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (user_id) values (new.id);
  insert into app_private.account_roles (user_id, role, is_active)
  values (new.id, 'citizen', true);
  insert into app_private.user_contacts (user_id) values (new.id);
  return new;
end;
$$;

revoke all on function app_private.bootstrap_auth_user() from public, anon, authenticated;
create trigger on_auth_user_created_haqsathi
  after insert on auth.users
  for each row execute function app_private.bootstrap_auth_user();

create or replace function app_private.touch_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

revoke all on function app_private.touch_updated_at() from public, anon, authenticated;
create trigger profiles_touch_updated_at before update on public.profiles
  for each row execute function app_private.touch_updated_at();
create trigger lawyer_public_profiles_touch_updated_at before update on public.lawyer_public_profiles
  for each row execute function app_private.touch_updated_at();
create trigger account_roles_touch_updated_at before update on app_private.account_roles
  for each row execute function app_private.touch_updated_at();
create trigger user_contacts_touch_updated_at before update on app_private.user_contacts
  for each row execute function app_private.touch_updated_at();
create trigger lawyer_credentials_touch_updated_at before update on app_private.lawyer_credentials
  for each row execute function app_private.touch_updated_at();
create trigger cases_touch_updated_at before update on app_private.cases
  for each row execute function app_private.touch_updated_at();

-- RLS policies: table grants and row policies are both required for access.
create policy profiles_select_own on public.profiles
  for select to authenticated using (user_id = (select auth.uid()));
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy consent_acceptances_select_own on public.consent_acceptances
  for select to authenticated using (user_id = (select auth.uid()));
create policy consent_acceptances_insert_own on public.consent_acceptances
  for insert to authenticated with check (user_id = (select auth.uid()));

create policy lawyer_public_profiles_select_listed_or_own on public.lawyer_public_profiles
  for select to anon, authenticated
  using (is_listed or user_id = (select auth.uid()));
create policy lawyer_public_profiles_update_own on public.lawyer_public_profiles
  for update to authenticated
  using (
    user_id = (select auth.uid())
    and (select app_private.can_edit_own_lawyer_profile())
  )
  with check (
    user_id = (select auth.uid())
    and (select app_private.can_edit_own_lawyer_profile())
  );

create policy practice_areas_read_active on public.practice_areas
  for select to anon, authenticated using (is_active);

create policy lawyer_practice_areas_read_listed_or_own on public.lawyer_practice_areas
  for select to anon, authenticated
  using (
    exists (
      select 1 from public.lawyer_public_profiles as lawyer
      where lawyer.user_id = lawyer_practice_areas.lawyer_user_id
        and (lawyer.is_listed or lawyer.user_id = (select auth.uid()))
    )
  );
create policy lawyer_practice_areas_insert_own on public.lawyer_practice_areas
  for insert to authenticated
  with check (
    lawyer_user_id = (select auth.uid())
    and (select app_private.can_edit_own_lawyer_profile())
    and exists (
      select 1 from public.practice_areas as practice_area
      where practice_area.id = lawyer_practice_areas.practice_area_id
        and practice_area.is_active
    )
  );
create policy lawyer_practice_areas_delete_own on public.lawyer_practice_areas
  for delete to authenticated
  using (
    lawyer_user_id = (select auth.uid())
    and (select app_private.can_edit_own_lawyer_profile())
  );

create policy lawyer_languages_read_listed_or_own on public.lawyer_languages
  for select to anon, authenticated
  using (
    exists (
      select 1 from public.lawyer_public_profiles as lawyer
      where lawyer.user_id = lawyer_languages.lawyer_user_id
        and (lawyer.is_listed or lawyer.user_id = (select auth.uid()))
    )
  );
create policy lawyer_languages_insert_own on public.lawyer_languages
  for insert to authenticated
  with check (
    lawyer_user_id = (select auth.uid())
    and (select app_private.can_edit_own_lawyer_profile())
  );
create policy lawyer_languages_delete_own on public.lawyer_languages
  for delete to authenticated
  using (
    lawyer_user_id = (select auth.uid())
    and (select app_private.can_edit_own_lawyer_profile())
  );

create policy lawyer_courts_read_listed_or_own on public.lawyer_courts
  for select to anon, authenticated
  using (
    exists (
      select 1 from public.lawyer_public_profiles as lawyer
      where lawyer.user_id = lawyer_courts.lawyer_user_id
        and (lawyer.is_listed or lawyer.user_id = (select auth.uid()))
    )
  );
create policy lawyer_courts_insert_own on public.lawyer_courts
  for insert to authenticated
  with check (
    lawyer_user_id = (select auth.uid())
    and (select app_private.can_edit_own_lawyer_profile())
  );
create policy lawyer_courts_delete_own on public.lawyer_courts
  for delete to authenticated
  using (
    lawyer_user_id = (select auth.uid())
    and (select app_private.can_edit_own_lawyer_profile())
  );

create policy consultation_requests_select_participant on public.consultation_requests
  for select to authenticated
  using ((select auth.uid()) in (citizen_id, lawyer_id));
create policy request_articles_select_participant on public.request_articles
  for select to authenticated
  using (
    exists (
      select 1
      from public.consultation_requests as request_record
      where request_record.id = request_articles.request_id
        and (select auth.uid()) in (request_record.citizen_id, request_record.lawyer_id)
    )
  );

create policy case_shares_select_participant on public.case_shares
  for select to authenticated
  using ((select auth.uid()) in (citizen_id, lawyer_user_id));
create policy case_updates_select_visible_participant on public.case_updates
  for select to authenticated
  using (
    (select app_private.can_read_case_update(
      case_id,
      lawyer_user_id,
      visible_to_client
    ))
  );

create policy notifications_select_recipient on public.notifications
  for select to authenticated using (recipient_id = (select auth.uid()));
create policy notifications_update_recipient on public.notifications
  for update to authenticated
  using (recipient_id = (select auth.uid()))
  with check (recipient_id = (select auth.uid()));

create policy question_history_select_own on public.question_history
  for select to authenticated
  using (citizen_id = (select auth.uid()) and (select app_private.has_active_role('citizen')));
create policy question_history_insert_own on public.question_history
  for insert to authenticated
  with check (citizen_id = (select auth.uid()) and (select app_private.has_active_role('citizen')));
create policy question_history_delete_own on public.question_history
  for delete to authenticated
  using (citizen_id = (select auth.uid()) and (select app_private.has_active_role('citizen')));

create policy article_versions_read_published on public.article_versions
  for select to anon, authenticated
  using (
    status = 'published'
    and reviewer_name is not null
    and reviewed_at is not null
    and published_at is not null
  );
create policy article_versions_read_admin on public.article_versions
  for select to authenticated
  using ((select app_private.has_active_role('admin')));

create policy helplines_read_verified_active on public.helplines
  for select to anon, authenticated
  using (active and verified_at is not null);
create policy helplines_read_admin on public.helplines
  for select to authenticated
  using ((select app_private.has_active_role('admin')));

create policy reports_select_reporter_or_admin on public.reports
  for select to authenticated
  using (
    reporter_id = (select auth.uid())
    or (select app_private.has_active_role('admin'))
  );
create policy reports_insert_own_citizen on public.reports
  for insert to authenticated
  with check (
    reporter_id = (select auth.uid())
    and reporter_id <> lawyer_id
    and (select app_private.has_active_role('citizen'))
    and exists (
      select 1 from public.lawyer_public_profiles as lawyer
      where lawyer.user_id = reports.lawyer_id and lawyer.is_listed
    )
  );

create policy private_account_roles_owner_read on app_private.account_roles
  for select to authenticated using (user_id = (select auth.uid()));
create policy private_contacts_owner_only on app_private.user_contacts
  for select to authenticated using (user_id = (select auth.uid()));
create policy private_credentials_owner_or_admin_read on app_private.lawyer_credentials
  for select to authenticated
  using (
    lawyer_user_id = (select auth.uid())
    or (select app_private.has_active_role('admin'))
  );
create policy private_cases_lawyer_read on app_private.cases
  for select to authenticated using (lawyer_id = (select auth.uid()));
create policy private_cases_lawyer_write on app_private.cases
  for all to authenticated
  using (
    lawyer_id = (select auth.uid())
    and (select app_private.has_active_role('lawyer'))
  )
  with check (
    lawyer_id = (select auth.uid())
    and (select app_private.has_active_role('lawyer'))
  );
create policy private_case_details_lawyer_only on app_private.case_private
  for all to authenticated
  using ((select app_private.owns_case(case_id)))
  with check ((select app_private.owns_case(case_id)));
create policy private_audit_admin_read on app_private.audit_events
  for select to authenticated using ((select app_private.has_active_role('admin')));

-- Explicit, minimum grants. No app role receives direct access to private schema tables.
grant usage on schema public to anon, authenticated;
grant usage on schema app_private to authenticated;
grant execute on function app_private.has_active_role(text) to authenticated;
grant execute on function app_private.can_edit_own_lawyer_profile() to authenticated;
grant execute on function app_private.owns_case(uuid) to authenticated;
grant execute on function app_private.can_read_case_update(uuid, uuid, boolean) to authenticated;
revoke all on function app_private.article_numbers_valid(text[]) from public, anon;
grant execute on function app_private.article_numbers_valid(text[]) to authenticated;
revoke all on all tables in schema app_private from public, anon, authenticated;
revoke all on all sequences in schema app_private from public, anon, authenticated;

revoke all on table public.profiles from public, anon, authenticated;
grant select on table public.profiles to authenticated;
grant update (display_name, city, locale) on table public.profiles to authenticated;

revoke all on table public.consent_acceptances from public, anon, authenticated;
grant select on table public.consent_acceptances to authenticated;
grant insert (user_id, consent_version) on table public.consent_acceptances to authenticated;

revoke all on table public.lawyer_public_profiles from public, anon, authenticated;
grant select on table public.lawyer_public_profiles to anon, authenticated;
grant update (
  display_name,
  bio,
  city,
  experience_years,
  consultation_fee_paisa,
  available,
  accepts_pro_bono,
  education,
  office_address,
  office_hours,
  case_highlights
) on table public.lawyer_public_profiles to authenticated;

revoke all on table public.practice_areas from public, anon, authenticated;
grant select on table public.practice_areas to anon, authenticated;
revoke all on table public.lawyer_practice_areas from public, anon, authenticated;
grant select on table public.lawyer_practice_areas to anon, authenticated;
grant insert (lawyer_user_id, practice_area_id) on table public.lawyer_practice_areas to authenticated;
grant delete on table public.lawyer_practice_areas to authenticated;
revoke all on table public.lawyer_languages from public, anon, authenticated;
grant select on table public.lawyer_languages to anon, authenticated;
grant insert (lawyer_user_id, language_code) on table public.lawyer_languages to authenticated;
grant delete on table public.lawyer_languages to authenticated;
revoke all on table public.lawyer_courts from public, anon, authenticated;
grant select on table public.lawyer_courts to anon, authenticated;
grant insert (lawyer_user_id, court_name) on table public.lawyer_courts to authenticated;
grant delete on table public.lawyer_courts to authenticated;

revoke all on table public.consultation_requests from public, anon, authenticated;
grant select on table public.consultation_requests to authenticated;
revoke all on table public.request_articles from public, anon, authenticated;
grant select on table public.request_articles to authenticated;
revoke all on table public.case_shares from public, anon, authenticated;
grant select on table public.case_shares to authenticated;
revoke all on table public.case_updates from public, anon, authenticated;
grant select on table public.case_updates to authenticated;

revoke all on table public.notifications from public, anon, authenticated;
grant select on table public.notifications to authenticated;
grant update (read_at) on table public.notifications to authenticated;

revoke all on table public.question_history from public, anon, authenticated;
grant select on table public.question_history to authenticated;
grant insert (citizen_id, question, matched_article_nos) on table public.question_history to authenticated;
grant delete on table public.question_history to authenticated;

revoke all on table public.article_versions from public, anon, authenticated;
grant select on table public.article_versions to anon, authenticated;
revoke all on table public.helplines from public, anon, authenticated;
grant select on table public.helplines to anon, authenticated;

revoke all on table public.reports from public, anon, authenticated;
grant select on table public.reports to authenticated;
grant insert (reporter_id, lawyer_id, reason, details) on table public.reports to authenticated;

revoke all on type public.consultation_purpose from public;
revoke all on type public.consultation_status from public;
revoke all on type public.case_stage from public;
revoke all on type public.content_status from public;
revoke all on type public.report_status from public;
revoke all on type public.notification_kind from public;
grant usage on type public.consultation_purpose to authenticated;
grant usage on type public.consultation_status to authenticated;
grant usage on type public.case_stage to authenticated;
grant usage on type public.content_status to anon, authenticated;
grant usage on type public.report_status to authenticated;
grant usage on type public.notification_kind to authenticated;

create or replace function public.get_my_account_status()
returns table (account_role_text text, is_active boolean)
language sql
stable
security definer
set search_path = ''
as $$
  select role_record.role::text, role_record.is_active
  from app_private.account_roles as role_record
  where role_record.user_id = (select auth.uid());
$$;

create or replace function public.record_consent_acceptance(p_consent_version text)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_accepted_at timestamptz;
begin
  if (select auth.uid()) is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if char_length(btrim(coalesce(p_consent_version, ''))) not between 1 and 80 then
    raise exception using errcode = '22023', message = 'Invalid consent version';
  end if;

  insert into public.consent_acceptances (user_id, consent_version)
  values ((select auth.uid()), btrim(p_consent_version))
  on conflict (user_id, consent_version) do nothing;

  select consent.accepted_at into v_accepted_at
  from public.consent_acceptances as consent
  where consent.user_id = (select auth.uid())
    and consent.consent_version = btrim(p_consent_version);
  return v_accepted_at;
end;
$$;

create or replace function public.get_my_contacts()
returns table (phone text, emergency_phone text)
language sql
stable
security definer
set search_path = ''
as $$
  select contacts.phone, contacts.emergency_phone
  from app_private.user_contacts as contacts
  where contacts.user_id = (select auth.uid());
$$;

create or replace function public.set_my_contacts(p_phone text, p_emergency_phone text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if (p_phone is not null and char_length(btrim(p_phone)) not between 3 and 32)
     or (p_emergency_phone is not null
       and char_length(btrim(p_emergency_phone)) not between 3 and 32) then
    raise exception using errcode = '22023', message = 'Invalid phone value';
  end if;

  insert into app_private.user_contacts (user_id, phone, emergency_phone)
  values ((select auth.uid()), nullif(btrim(p_phone), ''), nullif(btrim(p_emergency_phone), ''))
  on conflict (user_id) do update
  set phone = excluded.phone,
      emergency_phone = excluded.emergency_phone;
end;
$$;

create or replace function public.set_my_lawyer_office_pin(
  p_latitude numeric,
  p_longitude numeric,
  p_share_pin boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if not app_private.can_edit_own_lawyer_profile() then
    raise exception using errcode = '42501', message = 'Lawyer application required';
  end if;
  if p_share_pin is null then
    raise exception using errcode = '22023', message = 'An explicit pin-sharing choice is required';
  end if;
  if p_share_pin and (
    p_latitude is null or p_longitude is null
    or p_latitude not between -90 and 90
    or p_longitude not between -180 and 180
  ) then
    raise exception using errcode = '22023', message = 'Valid coordinates are required to share a pin';
  end if;

  update public.lawyer_public_profiles
  set office_latitude = case when p_share_pin then p_latitude else null end,
      office_longitude = case when p_share_pin then p_longitude else null end,
      office_pin_shared_at = case when p_share_pin then now() else null end
  where user_id = (select auth.uid());
  if not found then
    raise exception using errcode = '55000', message = 'Lawyer profile is not initialized';
  end if;
end;
$$;

create or replace function public.get_my_lawyer_application()
returns table (
  status text,
  submitted_license text,
  bar_council text,
  rejection_reason text,
  submitted_at timestamptz,
  reviewed_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    credentials.status::text,
    credentials.submitted_license,
    credentials.bar_council,
    credentials.rejection_reason,
    credentials.submitted_at,
    credentials.reviewed_at
  from app_private.lawyer_credentials as credentials
  where credentials.lawyer_user_id = (select auth.uid());
$$;

create or replace function public.admin_get_lawyer_applications(p_status text default 'pending')
returns table (
  lawyer_user_id uuid,
  display_name text,
  city text,
  submitted_license text,
  bar_council text,
  status text,
  rejection_reason text,
  submitted_at timestamptz,
  reviewed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not app_private.has_active_role('admin') then
    raise exception using errcode = '42501', message = 'Administrator access required';
  end if;
  if p_status not in ('pending', 'verified', 'rejected', 'suspended', 'all') then
    raise exception using errcode = '22023', message = 'Invalid application filter';
  end if;

  return query
  select
    credentials.lawyer_user_id,
    profile.display_name,
    profile.city,
    credentials.submitted_license,
    credentials.bar_council,
    credentials.status::text,
    credentials.rejection_reason,
    credentials.submitted_at,
    credentials.reviewed_at
  from app_private.lawyer_credentials as credentials
  join public.profiles as profile on profile.user_id = credentials.lawyer_user_id
  where p_status = 'all' or credentials.status::text = p_status
  order by credentials.submitted_at;
end;
$$;

create or replace function public.submit_lawyer_application(
  p_submitted_license text,
  p_bar_council text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status app_private.lawyer_application_status;
  v_user_id uuid := (select auth.uid());
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if not app_private.has_active_role('citizen') then
    raise exception using errcode = '42501', message = 'Active citizen account required';
  end if;
  if char_length(btrim(coalesce(p_submitted_license, ''))) not between 1 and 120
     or char_length(btrim(coalesce(p_bar_council, ''))) not between 1 and 160 then
    raise exception using errcode = '22023', message = 'Invalid license application';
  end if;

  select credentials.status into v_status
  from app_private.lawyer_credentials as credentials
  where credentials.lawyer_user_id = v_user_id
  for update;

  if v_status in ('pending', 'verified', 'suspended') then
    raise exception using errcode = '23505', message = 'An active lawyer application already exists';
  end if;

  insert into app_private.lawyer_credentials (
    lawyer_user_id,
    submitted_license,
    bar_council,
    status,
    rejection_reason,
    reviewed_by,
    reviewed_at,
    verified_license,
    submitted_at
  ) values (
    v_user_id,
    btrim(p_submitted_license),
    btrim(p_bar_council),
    'pending',
    null,
    null,
    null,
    null,
    now()
  )
  on conflict (lawyer_user_id) do update
  set submitted_license = excluded.submitted_license,
      bar_council = excluded.bar_council,
      status = 'pending',
      rejection_reason = null,
      reviewed_by = null,
      reviewed_at = null,
      verified_license = null,
      submitted_at = now();

  insert into public.lawyer_public_profiles (user_id, display_name)
  select profile.user_id, profile.display_name
  from public.profiles as profile
  where profile.user_id = v_user_id
  on conflict (user_id) do nothing;
end;
$$;

create or replace function public.review_lawyer_application(
  p_lawyer_user_id uuid,
  p_decision text,
  p_rejection_reason text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_credentials app_private.lawyer_credentials%rowtype;
  v_actor_id uuid := (select auth.uid());
begin
  if not app_private.has_active_role('admin') then
    raise exception using errcode = '42501', message = 'Administrator access required';
  end if;
  if p_lawyer_user_id = v_actor_id then
    raise exception using errcode = '42501', message = 'Self-approval is forbidden';
  end if;
  if p_decision is null or p_decision not in ('approve', 'reject') then
    raise exception using errcode = '22023', message = 'Invalid review decision';
  end if;
  if p_decision = 'reject'
     and char_length(btrim(coalesce(p_rejection_reason, ''))) not between 1 and 1000 then
    raise exception using errcode = '22023', message = 'A rejection reason is required';
  end if;

  select * into v_credentials
  from app_private.lawyer_credentials as credentials
  where credentials.lawyer_user_id = p_lawyer_user_id
  for update;
  if not found or v_credentials.status <> 'pending' then
    raise exception using errcode = '55000', message = 'Application is not pending review';
  end if;

  if p_decision = 'approve' then
    update app_private.lawyer_credentials
    set status = 'verified',
        verified_license = submitted_license,
        rejection_reason = null,
        reviewed_by = v_actor_id,
        reviewed_at = now()
    where lawyer_user_id = p_lawyer_user_id;

    update app_private.account_roles
    set role = 'lawyer', is_active = true
     where user_id = p_lawyer_user_id and role = 'citizen' and is_active;
    if not found then
      raise exception using errcode = '55000', message = 'Applicant account is not eligible for approval';
    end if;

    update public.lawyer_public_profiles
    set is_listed = true
    where user_id = p_lawyer_user_id;
  else
    update app_private.lawyer_credentials
    set status = 'rejected',
        verified_license = null,
        rejection_reason = btrim(p_rejection_reason),
        reviewed_by = v_actor_id,
        reviewed_at = now()
    where lawyer_user_id = p_lawyer_user_id;
  end if;

  insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
  values (v_actor_id, 'lawyer_application_' || p_decision, 'lawyer', p_lawyer_user_id::text,
    case when p_decision = 'reject' then btrim(p_rejection_reason) else null end);
  insert into public.notifications (recipient_id, kind, related_id)
  values (p_lawyer_user_id, 'lawyer_application_decided', p_lawyer_user_id);
end;
$$;

create or replace function public.submit_consultation_request(
  p_lawyer_id uuid,
  p_purpose public.consultation_purpose,
  p_description text,
  p_share_phone boolean,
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
  if not app_private.has_active_role('citizen') then
    raise exception using errcode = '42501', message = 'Active citizen account required';
  end if;
  if p_lawyer_id is null or p_purpose is null or p_idempotency_key is null
     or cardinality(coalesce(p_article_numbers, array[]::text[])) > 40
     or char_length(btrim(coalesce(p_description, ''))) not between 1 and 2000 then
    raise exception using errcode = '22023', message = 'Invalid consultation request';
  end if;

  select coalesce(
    array_agg(normalized.article_no order by normalized.article_no),
    array[]::text[]
  ) into v_articles
  from (
    select distinct upper(btrim(article.article_no)) as article_no
    from unnest(coalesce(p_article_numbers, array[]::text[])) as article(article_no)
  ) as normalized;

  if exists (
    select 1 from unnest(v_articles) as article(article_no)
    where article.article_no is null
       or article.article_no !~ '^(8|9|1[0-9]|2[0-8])[A-Z]?$'
  ) then
    raise exception using errcode = '22023', message = 'Invalid article identifier';
  end if;

  insert into public.consultation_requests (
    citizen_id, lawyer_id, purpose, description, share_phone, idempotency_key
  ) values (
    v_citizen_id, p_lawyer_id, p_purpose, btrim(p_description), coalesce(p_share_phone, false), p_idempotency_key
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
       or v_existing.share_phone is distinct from coalesce(p_share_phone, false)
       or v_existing_articles is distinct from v_articles then
      raise exception using errcode = '22023', message = 'Idempotency key reused with different request data';
    end if;
    return v_existing.id;
  end if;

  if not exists (
    select 1
    from public.lawyer_public_profiles as lawyer
    where lawyer.user_id = p_lawyer_id
      and lawyer.is_listed
      and lawyer.available
      and app_private.is_verified_active_lawyer(lawyer.user_id)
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
  p_decision public.consultation_status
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
  if p_decision is null or p_decision not in ('accepted', 'declined') then
    raise exception using errcode = '22023', message = 'Decision must be accepted or declined';
  end if;
  if not app_private.is_verified_active_lawyer((select auth.uid())) then
    raise exception using errcode = '42501', message = 'Verified active lawyer account required';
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
  set status = p_decision, decided_at = v_decided_at
  where id = p_request_id;
  insert into public.notifications (recipient_id, kind, related_id)
  values (v_request.citizen_id, 'consultation_decided', p_request_id);
  return v_decided_at;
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
begin
  if v_actor_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if not app_private.is_active_contact_account(v_actor_id) then
    return;
  end if;

  select case
    when request_record.citizen_id = v_actor_id then request_record.lawyer_id
    else request_record.citizen_id
  end into v_target_user_id
  from public.consultation_requests as request_record
  where request_record.id = p_request_id
    and request_record.status = 'accepted'
    and request_record.share_phone
    and v_actor_id in (request_record.citizen_id, request_record.lawyer_id);

  if v_target_user_id is null then
    return;
  end if;
  if not app_private.is_active_contact_account(v_target_user_id) then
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
    and app_private.is_verified_active_lawyer((select auth.uid()))
  order by case_record.created_at desc;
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
  p_payment_status text default 'unpaid'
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
  if not app_private.is_verified_active_lawyer(v_lawyer_id) then
    raise exception using errcode = '42501', message = 'Verified active lawyer account required';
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
  if p_payment_status is null or p_payment_status not in ('unpaid', 'free') then
    raise exception using errcode = '22023', message = 'New cases cannot be marked paid';
  end if;
  v_payment_status := p_payment_status::app_private.payment_status;
  if (v_payment_status = 'free' and p_fee_amount_paisa <> 0)
     or (v_payment_status = 'unpaid' and p_fee_amount_paisa = 0) then
    raise exception using errcode = '22023', message = 'Fee and payment status do not match';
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

  insert into app_private.cases (
    lawyer_id, accepted_request_id, shared_citizen_id, title, court, case_type,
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

  if v_citizen_id is not null then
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
begin
  if not app_private.is_verified_active_lawyer((select auth.uid())) then
    raise exception using errcode = '42501', message = 'Verified active lawyer account required';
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
  where case_id = p_case_id;
  if v_case.shared_citizen_id is not null then
    insert into public.notifications (recipient_id, kind, related_id)
    values (v_case.shared_citizen_id, 'case_stage_changed', p_case_id);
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
  if not app_private.is_verified_active_lawyer((select auth.uid())) then
    raise exception using errcode = '42501', message = 'Verified active lawyer account required';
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
  where case_share.case_id = p_case_id;
  if p_visible_to_client and v_citizen_id is null then
    raise exception using errcode = '22023', message = 'Case has no selected client';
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
  if not app_private.is_verified_active_lawyer((select auth.uid())) then
    raise exception using errcode = '42501', message = 'Verified active lawyer account required';
  end if;
  update app_private.case_private as private_record
  set payment_status = 'paid', paid_at = v_paid_at
  from app_private.cases as case_record
  where private_record.case_id = p_case_id
    and case_record.id = private_record.case_id
    and case_record.lawyer_id = (select auth.uid())
    and private_record.payment_status = 'unpaid'
    and private_record.fee_amount_paisa > 0;
  if not found then
    raise exception using errcode = '55000', message = 'Unpaid fee not found for this lawyer';
  end if;
  return v_paid_at;
end;
$$;

create or replace function public.admin_get_audit_events(p_limit integer default 50)
returns table (
  actor_id uuid,
  action text,
  target_type text,
  target_id text,
  occurred_at timestamptz,
  reason text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not app_private.has_active_role('admin') then
    raise exception using errcode = '42501', message = 'Administrator access required';
  end if;
  if p_limit not between 1 and 100 then
    raise exception using errcode = '22023', message = 'Limit must be between 1 and 100';
  end if;
  return query
  select event.actor_id, event.action, event.target_type, event.target_id,
    event.occurred_at, event.reason
  from app_private.audit_events as event
  order by event.occurred_at desc
  limit p_limit;
end;
$$;

-- No helper accepts an arbitrary user identity for an authorization decision.
revoke all on function app_private.has_active_role(text) from public, anon;
revoke all on function app_private.can_edit_own_lawyer_profile() from public, anon;
revoke all on function app_private.owns_case(uuid) from public, anon;
revoke all on function app_private.can_read_case_update(uuid, uuid, boolean) from public, anon;
revoke all on function app_private.is_verified_active_lawyer(uuid) from public, anon, authenticated;
revoke all on function app_private.is_active_contact_account(uuid) from public, anon, authenticated;
grant execute on function app_private.has_active_role(text) to authenticated;
grant execute on function app_private.can_edit_own_lawyer_profile() to authenticated;
grant execute on function app_private.owns_case(uuid) to authenticated;
grant execute on function app_private.can_read_case_update(uuid, uuid, boolean) to authenticated;

revoke all on function public.get_my_account_status() from public, anon;
revoke all on function public.record_consent_acceptance(text) from public, anon;
revoke all on function public.get_my_contacts() from public, anon;
revoke all on function public.set_my_contacts(text, text) from public, anon;
revoke all on function public.set_my_lawyer_office_pin(numeric, numeric, boolean) from public, anon;
revoke all on function public.get_my_lawyer_application() from public, anon;
revoke all on function public.admin_get_lawyer_applications(text) from public, anon;
revoke all on function public.submit_lawyer_application(text, text) from public, anon;
revoke all on function public.review_lawyer_application(uuid, text, text) from public, anon;
revoke all on function public.submit_consultation_request(
  uuid, public.consultation_purpose, text, boolean, uuid, text[]
) from public, anon;
revoke all on function public.decide_consultation_request(
  uuid, public.consultation_status
) from public, anon;
revoke all on function public.get_accepted_contact(uuid) from public, anon;
revoke all on function public.get_my_cases() from public, anon;
revoke all on function public.create_case(
  uuid, text, text, text, text, timestamptz, integer, text, bigint, text
) from public, anon;
revoke all on function public.advance_case_stage(uuid, public.case_stage) from public, anon;
revoke all on function public.post_case_update(uuid, text, boolean) from public, anon;
revoke all on function public.mark_case_paid(uuid) from public, anon;
revoke all on function public.admin_get_audit_events(integer) from public, anon;

grant execute on function public.get_my_account_status() to authenticated;
grant execute on function public.record_consent_acceptance(text) to authenticated;
grant execute on function public.get_my_contacts() to authenticated;
grant execute on function public.set_my_contacts(text, text) to authenticated;
grant execute on function public.set_my_lawyer_office_pin(numeric, numeric, boolean) to authenticated;
grant execute on function public.get_my_lawyer_application() to authenticated;
grant execute on function public.admin_get_lawyer_applications(text) to authenticated;
grant execute on function public.submit_lawyer_application(text, text) to authenticated;
grant execute on function public.review_lawyer_application(uuid, text, text) to authenticated;
grant execute on function public.submit_consultation_request(
  uuid, public.consultation_purpose, text, boolean, uuid, text[]
) to authenticated;
grant execute on function public.decide_consultation_request(
  uuid, public.consultation_status
) to authenticated;
grant execute on function public.get_accepted_contact(uuid) to authenticated;
grant execute on function public.get_my_cases() to authenticated;
grant execute on function public.create_case(
  uuid, text, text, text, text, timestamptz, integer, text, bigint, text
) to authenticated;
grant execute on function public.advance_case_stage(uuid, public.case_stage) to authenticated;
grant execute on function public.post_case_update(uuid, text, boolean) to authenticated;
grant execute on function public.mark_case_paid(uuid) to authenticated;
grant execute on function public.admin_get_audit_events(integer) to authenticated;
