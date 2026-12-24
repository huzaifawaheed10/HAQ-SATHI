-- Takes lawyer_application_name.sql out again. An application can then be sent
-- and approved without a name, as before, and only by an app that does not send
-- one. Names that were already saved stay.
--
-- One statement, so either all of it happens or nothing.
--
-- Afterwards mark it as undone, so that the next `supabase db push` applies it
-- again: supabase migration repair --status reverted <version>
do $undo$
begin
drop function public.submit_lawyer_application(text, text, text);

create function public.submit_lawyer_application(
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

revoke all on function public.submit_lawyer_application(text, text) from public, anon;
grant execute on function public.submit_lawyer_application(text, text) to authenticated;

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

drop function app_private.is_full_name(text);
end;
$undo$;
