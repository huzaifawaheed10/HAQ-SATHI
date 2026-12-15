-- Admin moderation, report resolution, suspension, and bounded audit pagination.
-- Draft only. Do not apply to a hosted project without explicit owner approval.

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

  insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
  values (p_actor_id, 'lawyer_suspended', 'lawyer', p_lawyer_user_id::text, btrim(p_reason));
end;
$$;

create or replace function public.admin_reinstate_lawyer(
  p_lawyer_user_id uuid,
  p_reason text,
  p_list_after_reinstatement boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_credentials app_private.lawyer_credentials%rowtype;
  v_role app_private.account_role;
  v_is_active boolean;
begin
  if not app_private.has_active_role('admin')
     or not app_private.has_current_consent()
     or p_lawyer_user_id is null
     or v_actor_id = p_lawyer_user_id then
    raise exception using errcode = '42501', message = 'Active administrator with current consent required';
  end if;
  if p_list_after_reinstatement is null
     or char_length(btrim(coalesce(p_reason, ''))) not between 1 and 1000 then
    raise exception using errcode = '22023', message = 'Reinstatement reason and listing choice are required';
  end if;

  -- Keep the same credentials -> account-role order used by suspension and
  -- lawyer workflow mutations. A suspended identity is never self-restored.
  select credentials.* into v_credentials
  from app_private.lawyer_credentials as credentials
  where credentials.lawyer_user_id = p_lawyer_user_id
  for update;
  if not found or v_credentials.status <> 'suspended'
     or v_credentials.verified_license is null then
    raise exception using errcode = '55000', message = 'Lawyer is not eligible for reinstatement';
  end if;

  select account_role.role, account_role.is_active
  into v_role, v_is_active
  from app_private.account_roles as account_role
  where account_role.user_id = p_lawyer_user_id
  for update;
  if not found or v_role <> 'lawyer' or not v_is_active then
    raise exception using errcode = '55000', message = 'Lawyer account is not active';
  end if;
  if p_list_after_reinstatement
     and not app_private.user_has_current_consent(p_lawyer_user_id) then
    raise exception using errcode = '42501', message = 'Lawyer must accept current consent before relisting';
  end if;

  update app_private.lawyer_credentials
  set status = 'verified',
      suspension_reason = null,
      rejection_reason = null,
      reviewed_by = v_actor_id,
      reviewed_at = now()
  where lawyer_user_id = p_lawyer_user_id;
  update public.lawyer_public_profiles
  set is_listed = p_list_after_reinstatement
  where user_id = p_lawyer_user_id;

  insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
  values (v_actor_id, 'lawyer_reinstated', 'lawyer', p_lawyer_user_id::text, btrim(p_reason));
end;
$$;

create or replace function public.admin_suspend_lawyer(
  p_lawyer_user_id uuid,
  p_reason text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not app_private.has_active_role('admin')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active administrator with current consent required';
  end if;
  perform app_private.suspend_verified_lawyer(
    p_lawyer_user_id, (select auth.uid()), p_reason
  );
end;
$$;

create or replace function public.admin_resolve_report(
  p_report_id uuid,
  p_decision text,
  p_resolution_reason text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_report public.reports%rowtype;
  v_lawyer_status app_private.lawyer_application_status;
  v_actor_id uuid := (select auth.uid());
begin
  if not app_private.has_active_role('admin')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active administrator with current consent required';
  end if;
  if p_decision is null or p_decision not in ('dismiss', 'suspend')
     or char_length(btrim(coalesce(p_resolution_reason, ''))) not between 1 and 1000 then
    raise exception using errcode = '22023', message = 'Invalid report resolution';
  end if;

  select report.* into v_report
  from public.reports as report
  where report.id = p_report_id
  for update;
  if not found or v_report.status <> 'open' then
    raise exception using errcode = '55000', message = 'Report is unavailable or already resolved';
  end if;

  if p_decision = 'suspend' then
    select credentials.status into v_lawyer_status
    from app_private.lawyer_credentials as credentials
    where credentials.lawyer_user_id = v_report.lawyer_id
    for update;
    if v_lawyer_status = 'verified' then
      perform app_private.suspend_verified_lawyer(
        v_report.lawyer_id, v_actor_id, p_resolution_reason
      );
    elsif v_lawyer_status is distinct from 'suspended' then
      raise exception using errcode = '55000', message = 'Reported lawyer is not eligible for suspension';
    end if;
  end if;

  update public.reports
  set status = case when p_decision = 'dismiss' then 'dismissed'::public.report_status
    else 'action_taken'::public.report_status end,
      resolution_reason = btrim(p_resolution_reason),
      reviewed_by = v_actor_id,
      reviewed_at = now()
  where id = p_report_id;

  insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
  values (
    v_actor_id,
    case when p_decision = 'dismiss' then 'report_dismissed' else 'report_resolved_action_taken' end,
    'report', p_report_id::text, btrim(p_resolution_reason)
  );
end;
$$;

create or replace function public.admin_get_audit_events(
  p_limit integer default 50,
  p_before_occurred_at timestamptz default null,
  p_before_event_id uuid default null
)
returns table (
  event_id uuid,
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
  if not app_private.has_active_role('admin')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active administrator with current consent required';
  end if;
  if p_limit is null or p_limit not between 1 and 100 then
    raise exception using errcode = '22023', message = 'Limit must be between 1 and 100';
  end if;
  if (p_before_occurred_at is null) <> (p_before_event_id is null) then
    raise exception using errcode = '22023', message = 'Both audit cursor values must be supplied together';
  end if;

  return query
  select event.id, event.actor_id, event.action, event.target_type,
    event.target_id, event.occurred_at, event.reason
  from app_private.audit_events as event
  where p_before_occurred_at is null
    or (event.occurred_at, event.id) < (p_before_occurred_at, p_before_event_id)
  order by event.occurred_at desc, event.id desc
  limit p_limit;
end;
$$;

revoke all on function app_private.suspend_verified_lawyer(uuid, uuid, text)
  from public, anon, authenticated;
revoke all on function public.admin_suspend_lawyer(uuid, text) from public, anon;
revoke all on function public.admin_reinstate_lawyer(uuid, text, boolean) from public, anon;
revoke all on function public.admin_resolve_report(uuid, text, text) from public, anon;
revoke all on function public.admin_get_audit_events(integer, timestamptz, uuid) from public, anon;

grant execute on function public.admin_suspend_lawyer(uuid, text) to authenticated;
grant execute on function public.admin_reinstate_lawyer(uuid, text, boolean) to authenticated;
grant execute on function public.admin_resolve_report(uuid, text, text) to authenticated;
grant execute on function public.admin_get_audit_events(integer, timestamptz, uuid) to authenticated;
