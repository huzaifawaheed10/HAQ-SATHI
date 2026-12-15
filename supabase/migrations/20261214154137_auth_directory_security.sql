-- Auth bootstrap, current consent, lawyer directory rules, account RPCs, RLS and grants.
-- Draft only. Do not apply to any hosted project without owner approval.

create or replace function app_private.current_consent_version()
returns text
language sql
immutable
set search_path = ''
as $$
  select 'privacy-safety-v1'::text;
$$;

create or replace function app_private.user_has_current_consent(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_user_id is not null and exists (
    select 1
    from public.consent_acceptances as consent
    where consent.user_id = p_user_id
      and consent.consent_version = app_private.current_consent_version()
  );
$$;

create or replace function app_private.has_current_consent()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select app_private.user_has_current_consent((select auth.uid()));
$$;

create or replace function app_private.has_active_role(p_role text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_role is not null and exists (
    select 1
    from app_private.account_roles as account_role
    where account_role.user_id = (select auth.uid())
      and account_role.role::text = p_role
      and account_role.is_active
  );
$$;

create or replace function app_private.has_active_app_account()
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
      and account_role.is_active
  );
$$;

create or replace function app_private.has_verified_active_lawyer()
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
    where account_role.user_id = (select auth.uid())
      and account_role.role = 'lawyer'
      and account_role.is_active
      and credentials.status = 'verified'
      and app_private.user_has_current_consent(account_role.user_id)
  );
$$;

-- Lock the authoritative lawyer rows before any workflow mutation. Suspension,
-- reinstatement, request decisions, request creation and case writes use the same
-- credentials -> account-role lock order to serialize account-state transitions.
create or replace function app_private.lock_verified_active_lawyer(p_user_id uuid)
returns boolean
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_credential_status app_private.lawyer_application_status;
  v_role app_private.account_role;
  v_is_active boolean;
begin
  if p_user_id is null then
    return false;
  end if;

  select credentials.status into v_credential_status
  from app_private.lawyer_credentials as credentials
  where credentials.lawyer_user_id = p_user_id
  for update;
  if not found then
    return false;
  end if;

  select account_role.role, account_role.is_active
  into v_role, v_is_active
  from app_private.account_roles as account_role
  where account_role.user_id = p_user_id
  for update;
  if not found then
    return false;
  end if;

  return v_role = 'lawyer'
    and v_is_active
    and v_credential_status = 'verified'
    and app_private.user_has_current_consent(p_user_id);
end;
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
            select 1
            from app_private.lawyer_credentials as credentials
            where credentials.lawyer_user_id = p_user_id
              and credentials.status = 'verified'
          )
        )
      )
  );
$$;

create or replace function app_private.has_active_contact_account()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select app_private.is_active_contact_account((select auth.uid()));
$$;

create or replace function app_private.is_publicly_visible_lawyer(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.lawyer_public_profiles as lawyer_profile
    join app_private.account_roles as account_role
      on account_role.user_id = lawyer_profile.user_id
    join app_private.lawyer_credentials as credentials
      on credentials.lawyer_user_id = lawyer_profile.user_id
    where lawyer_profile.user_id = p_user_id
      and lawyer_profile.is_listed
      and account_role.role = 'lawyer'
      and account_role.is_active
      and credentials.status = 'verified'
      and app_private.user_has_current_consent(account_role.user_id)
  );
$$;
comment on function app_private.is_publicly_visible_lawyer(uuid) is
  'Public RLS predicate for a target lawyer ID; returns only whether the target is eligible for discovery, never private profile or credential data.';

create or replace function app_private.can_edit_own_lawyer_profile()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select app_private.has_current_consent() and exists (
    select 1
    from app_private.lawyer_credentials as credentials
    where credentials.lawyer_user_id = (select auth.uid())
      and (
        (credentials.status in ('pending', 'rejected')
          and app_private.has_active_role('citizen'))
        or (credentials.status = 'verified'
          and app_private.has_verified_active_lawyer())
      )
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
  select (
    p_lawyer_user_id = (select auth.uid())
    and app_private.has_verified_active_lawyer()
    and app_private.has_current_consent()
  ) or (
    p_visible_to_client
    and app_private.is_active_contact_account((select auth.uid()))
    and app_private.has_current_consent()
    and exists (
      select 1
      from public.case_shares as case_share
      where case_share.case_id = p_case_id
        and case_share.citizen_id = (select auth.uid())
    )
  );
$$;

create or replace function app_private.ensure_auth_user_rows(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_user_id is null then
    raise exception using errcode = '22023', message = 'Auth user ID is required';
  end if;
  insert into public.profiles (user_id) values (p_user_id)
  on conflict (user_id) do nothing;
  insert into app_private.account_roles (user_id, role, is_active)
  values (p_user_id, 'citizen', true)
  on conflict (user_id) do nothing;
  insert into app_private.user_contacts (user_id) values (p_user_id)
  on conflict (user_id) do nothing;
end;
$$;

revoke all on function app_private.ensure_auth_user_rows(uuid) from public, anon, authenticated;

create or replace function app_private.bootstrap_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform app_private.ensure_auth_user_rows(new.id);
  return new;
end;
$$;

revoke all on function app_private.bootstrap_auth_user() from public, anon, authenticated;
create trigger on_auth_user_created_haqsathi
  after insert on auth.users
  for each row execute function app_private.bootstrap_auth_user();

-- Backfill Auth users that existed before this app trigger was installed.
-- Metadata is deliberately ignored; every unprovisioned account starts as a citizen.
select app_private.ensure_auth_user_rows(auth_user.id)
from auth.users as auth_user;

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

create or replace function app_private.sync_lawyer_display_name()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.display_name is distinct from old.display_name then
    update public.lawyer_public_profiles as lawyer_profile
    set display_name = new.display_name
    where lawyer_profile.user_id = new.user_id
      and lawyer_profile.display_name is distinct from new.display_name;
  end if;
  return new;
end;
$$;

revoke all on function app_private.sync_lawyer_display_name() from public, anon, authenticated;
update public.lawyer_public_profiles as lawyer_profile
set display_name = profile.display_name
from public.profiles as profile
where profile.user_id = lawyer_profile.user_id
  and lawyer_profile.display_name is distinct from profile.display_name;
create trigger profiles_sync_lawyer_display_name
  after update of display_name on public.profiles
  for each row execute function app_private.sync_lawyer_display_name();

create or replace function public.get_my_account_status()
returns table (
  account_role_text text,
  is_active boolean,
  lawyer_status text,
  required_consent_version text,
  has_current_consent boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    account_role.role::text,
    account_role.is_active,
    credentials.status::text,
    app_private.current_consent_version(),
    app_private.user_has_current_consent(account_role.user_id)
  from app_private.account_roles as account_role
  left join app_private.lawyer_credentials as credentials
    on credentials.lawyer_user_id = account_role.user_id
  where account_role.user_id = (select auth.uid());
$$;

create or replace function public.record_consent_acceptance(p_consent_version text)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_accepted_at timestamptz;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if p_consent_version is distinct from app_private.current_consent_version() then
    raise exception using errcode = '22023', message = 'Current consent version is required';
  end if;
  if not exists (
    select 1 from app_private.account_roles as account_role
    where account_role.user_id = v_user_id and account_role.is_active
  ) then
    raise exception using errcode = '42501', message = 'Active account required';
  end if;

  insert into public.consent_acceptances (user_id, consent_version)
  values (v_user_id, app_private.current_consent_version())
  on conflict (user_id, consent_version) do nothing;

  select consent.accepted_at into v_accepted_at
  from public.consent_acceptances as consent
  where consent.user_id = v_user_id
    and consent.consent_version = app_private.current_consent_version();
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
  where contacts.user_id = (select auth.uid())
    and app_private.is_active_contact_account((select auth.uid()))
    and app_private.has_current_consent();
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
  if not app_private.is_active_contact_account((select auth.uid()))
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active account with current consent required';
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
    raise exception using errcode = '42501', message = 'Eligible lawyer application required';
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
  verified_license text,
  bar_council text,
  rejection_reason text,
  suspension_reason text,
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
    credentials.verified_license,
    credentials.bar_council,
    credentials.rejection_reason,
    credentials.suspension_reason,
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
  verified_license text,
  bar_council text,
  status text,
  rejection_reason text,
  suspension_reason text,
  submitted_at timestamptz,
  reviewed_at timestamptz
)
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
  if p_status is null
     or p_status not in ('pending', 'verified', 'rejected', 'suspended', 'all') then
    raise exception using errcode = '22023', message = 'Invalid application filter';
  end if;

  return query
  select
    credentials.lawyer_user_id,
    profile.display_name,
    profile.city,
    credentials.submitted_license,
    credentials.verified_license,
    credentials.bar_council,
    credentials.status::text,
    credentials.rejection_reason,
    credentials.suspension_reason,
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
  if not app_private.has_active_role('citizen')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active citizen account with current consent required';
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
    raise exception using errcode = '23505', message = 'Application cannot be submitted in its current state';
  end if;

  insert into app_private.lawyer_credentials (
    lawyer_user_id, submitted_license, bar_council, status, rejection_reason,
    suspension_reason, reviewed_by, reviewed_at, verified_license, submitted_at
  ) values (
    v_user_id, btrim(p_submitted_license), btrim(p_bar_council), 'pending', null,
    null, null, null, null, now()
  )
  on conflict (lawyer_user_id) do update
  set submitted_license = excluded.submitted_license,
      bar_council = excluded.bar_council,
      status = 'pending',
      rejection_reason = null,
      suspension_reason = null,
      reviewed_by = null,
      reviewed_at = null,
      verified_license = null,
      submitted_at = now();

  insert into public.lawyer_public_profiles (user_id, display_name)
  select profile.user_id, profile.display_name
  from public.profiles as profile
  where profile.user_id = v_user_id
  on conflict (user_id) do update
  set display_name = excluded.display_name;
end;
$$;

create or replace function public.review_lawyer_application(
  p_lawyer_user_id uuid,
  p_decision text,
  p_rejection_reason text default null,
  p_verified_license text default null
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
  if not app_private.has_active_role('admin')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active administrator with current consent required';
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
    if char_length(btrim(coalesce(p_verified_license, ''))) not between 1 and 120
       or lower(btrim(p_verified_license)) <> lower(btrim(v_credentials.submitted_license)) then
      raise exception using errcode = '22023',
        message = 'Verified license must match the applicant submitted license';
    end if;

    update app_private.lawyer_credentials
    set status = 'verified',
        verified_license = btrim(p_verified_license),
        rejection_reason = null,
        suspension_reason = null,
        reviewed_by = v_actor_id,
        reviewed_at = now()
    where lawyer_user_id = p_lawyer_user_id;

    update app_private.account_roles
    set role = 'lawyer'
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
        suspension_reason = null,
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

-- Policies for each supported operation. app_private tables remain grant-denied.
create policy profiles_select_own on public.profiles
  for select to authenticated using (user_id = (select auth.uid()));
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (
    user_id = (select auth.uid())
    and (select app_private.has_active_app_account())
    and (select app_private.has_current_consent())
  )
  with check (
    user_id = (select auth.uid())
    and (select app_private.has_active_app_account())
    and (select app_private.has_current_consent())
  );

create policy consent_acceptances_select_own on public.consent_acceptances
  for select to authenticated using (user_id = (select auth.uid()));

create policy lawyer_public_profiles_select_directory on public.lawyer_public_profiles
  for select to anon, authenticated
  using (
    user_id = (select auth.uid())
    or app_private.is_publicly_visible_lawyer(user_id)
  );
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

create policy lawyer_practice_areas_read_directory on public.lawyer_practice_areas
  for select to anon, authenticated
  using (
    lawyer_user_id = (select auth.uid())
    or app_private.is_publicly_visible_lawyer(lawyer_user_id)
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

create policy lawyer_languages_read_directory on public.lawyer_languages
  for select to anon, authenticated
  using (
    lawyer_user_id = (select auth.uid())
    or app_private.is_publicly_visible_lawyer(lawyer_user_id)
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

create policy lawyer_courts_read_directory on public.lawyer_courts
  for select to anon, authenticated
  using (
    lawyer_user_id = (select auth.uid())
    or app_private.is_publicly_visible_lawyer(lawyer_user_id)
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
  using (
    (citizen_id = (select auth.uid())
      and (select app_private.has_active_role('citizen'))
      and (select app_private.has_current_consent()))
    or (lawyer_id = (select auth.uid())
      and (select app_private.has_verified_active_lawyer())
      and (select app_private.has_current_consent()))
  );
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
  using (
    (citizen_id = (select auth.uid())
      and (select app_private.has_active_contact_account())
      and (select app_private.has_current_consent()))
    or (lawyer_user_id = (select auth.uid())
      and (select app_private.has_verified_active_lawyer())
      and (select app_private.has_current_consent()))
  );
create policy case_updates_select_visible_participant on public.case_updates
  for select to authenticated
  using ((select app_private.can_read_case_update(case_id, lawyer_user_id, visible_to_client)));

create policy notifications_select_recipient on public.notifications
  for select to authenticated
  using (recipient_id = (select auth.uid())
    and (select app_private.has_active_app_account())
    and (select app_private.has_current_consent()));
create policy notifications_update_recipient on public.notifications
  for update to authenticated
  using (recipient_id = (select auth.uid())
    and (select app_private.has_active_app_account())
    and (select app_private.has_current_consent()))
  with check (recipient_id = (select auth.uid())
    and (select app_private.has_active_app_account())
    and (select app_private.has_current_consent()));

create policy question_history_select_own on public.question_history
  for select to authenticated
  using (citizen_id = (select auth.uid())
    and (select app_private.has_active_role('citizen'))
    and (select app_private.has_current_consent()));
create policy question_history_insert_own on public.question_history
  for insert to authenticated
  with check (citizen_id = (select auth.uid())
    and (select app_private.has_active_role('citizen'))
    and (select app_private.has_current_consent()));
create policy question_history_delete_own on public.question_history
  for delete to authenticated
  using (citizen_id = (select auth.uid())
    and (select app_private.has_active_role('citizen'))
    and (select app_private.has_current_consent()));

create policy article_versions_read_published on public.article_versions
  for select to anon, authenticated
  using (status = 'published'
    and reviewer_name is not null
    and reviewed_at is not null
    and published_at is not null);
create policy article_versions_read_admin on public.article_versions
  for select to authenticated
  using ((select app_private.has_active_role('admin'))
    and (select app_private.has_current_consent()));

create policy helplines_read_verified_active on public.helplines
  for select to anon, authenticated using (active and verified_at is not null);
create policy helplines_read_admin on public.helplines
  for select to authenticated
  using ((select app_private.has_active_role('admin'))
    and (select app_private.has_current_consent()));

create policy reports_select_reporter_or_admin on public.reports
  for select to authenticated
  using (
    (reporter_id = (select auth.uid())
      and (select app_private.has_active_role('citizen'))
      and (select app_private.has_current_consent()))
    or ((select app_private.has_active_role('admin'))
      and (select app_private.has_current_consent()))
  );
create policy reports_insert_own_citizen on public.reports
  for insert to authenticated
  with check (
    reporter_id = (select auth.uid())
    and reporter_id <> lawyer_id
    and (select app_private.has_active_role('citizen'))
    and (select app_private.has_current_consent())
    and app_private.is_publicly_visible_lawyer(lawyer_id)
  );

-- Internal helper routines are private. Only policy helpers are callable by API roles.
revoke all on all functions in schema app_private from public, anon, authenticated;
grant execute on function app_private.has_active_role(text) to authenticated;
grant execute on function app_private.has_active_app_account() to authenticated;
grant execute on function app_private.has_current_consent() to authenticated;
grant execute on function app_private.has_verified_active_lawyer() to authenticated;
grant execute on function app_private.has_active_contact_account() to authenticated;
grant execute on function app_private.can_edit_own_lawyer_profile() to authenticated;
grant execute on function app_private.can_read_case_update(uuid, uuid, boolean) to authenticated;
grant execute on function app_private.is_publicly_visible_lawyer(uuid) to anon, authenticated;
grant execute on function app_private.article_numbers_valid(text[]) to authenticated;

grant usage on schema public to anon, authenticated;
grant usage on schema app_private to anon, authenticated;
revoke all on all tables in schema app_private from public, anon, authenticated;
revoke all on all sequences in schema app_private from public, anon, authenticated;
revoke all on all sequences in schema public from public, anon, authenticated;

revoke all on table public.profiles from public, anon, authenticated;
grant select on table public.profiles to authenticated;
grant update (display_name, city, locale) on table public.profiles to authenticated;

revoke all on table public.consent_acceptances from public, anon, authenticated;
grant select on table public.consent_acceptances to authenticated;

revoke all on table public.lawyer_public_profiles from public, anon, authenticated;
grant select on table public.lawyer_public_profiles to anon, authenticated;
grant update (
  bio, city, experience_years, consultation_fee_paisa, available,
  accepts_pro_bono, education, office_address, office_hours, case_highlights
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

revoke all on type public.consultation_purpose from public, anon, authenticated;
revoke all on type public.consultation_status from public, anon, authenticated;
revoke all on type public.case_stage from public, anon, authenticated;
revoke all on type public.content_status from public, anon, authenticated;
revoke all on type public.report_status from public, anon, authenticated;
revoke all on type public.notification_kind from public, anon, authenticated;
grant usage on type public.consultation_purpose to authenticated;
grant usage on type public.consultation_status to authenticated;
grant usage on type public.case_stage to authenticated;
grant usage on type public.content_status to anon, authenticated;
grant usage on type public.report_status to authenticated;
grant usage on type public.notification_kind to authenticated;

revoke all on function public.get_my_account_status() from public, anon;
revoke all on function public.record_consent_acceptance(text) from public, anon;
revoke all on function public.get_my_contacts() from public, anon;
revoke all on function public.set_my_contacts(text, text) from public, anon;
revoke all on function public.set_my_lawyer_office_pin(numeric, numeric, boolean) from public, anon;
revoke all on function public.get_my_lawyer_application() from public, anon;
revoke all on function public.admin_get_lawyer_applications(text) from public, anon;
revoke all on function public.submit_lawyer_application(text, text) from public, anon;
revoke all on function public.review_lawyer_application(uuid, text, text, text) from public, anon;
grant execute on function public.get_my_account_status() to authenticated;
grant execute on function public.record_consent_acceptance(text) to authenticated;
grant execute on function public.get_my_contacts() to authenticated;
grant execute on function public.set_my_contacts(text, text) to authenticated;
grant execute on function public.set_my_lawyer_office_pin(numeric, numeric, boolean) to authenticated;
grant execute on function public.get_my_lawyer_application() to authenticated;
grant execute on function public.admin_get_lawyer_applications(text) to authenticated;
grant execute on function public.submit_lawyer_application(text, text) to authenticated;
grant execute on function public.review_lawyer_application(uuid, text, text, text) to authenticated;
