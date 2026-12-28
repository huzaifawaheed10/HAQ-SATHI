-- Takes terms_reports_blocks.sql out again. One statement: all of it, or
-- nothing. Accepted terms, blocks and reports about citizens are dropped, and
-- suspended citizens are switched on again. The pg_cron extension stays.
--
-- Afterwards mark it as undone: supabase migration repair --status reverted
-- <version>
do $undo$
begin
perform cron.unschedule('haqsathi-erase-old-records');
update app_private.account_roles set is_active = true
where user_id in (select user_id from app_private.citizen_suspensions);

drop trigger on_auth_user_deleted_haqsathi on auth.users;
drop function app_private.forget_in_citizen_reports();

-- As account_deletion.sql left it.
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

drop function public.get_my_suspension_reason();
drop function public.admin_reinstate_citizen(uuid, text);
drop function public.admin_get_suspended_citizens();
drop function public.admin_resolve_citizen_report(uuid, text, text);
drop function public.admin_get_citizen_reports();
drop function public.report_citizen(text, text, uuid, uuid);
drop table app_private.citizen_suspensions;
drop table public.citizen_reports;

drop trigger reports_terms on public.reports;
drop trigger case_updates_terms on public.case_updates;
drop trigger case_updates_blocked on public.case_updates;
drop trigger case_shares_terms on public.case_shares;
drop trigger case_shares_blocked on public.case_shares;
drop trigger consultation_requests_terms on public.consultation_requests;
drop trigger consultation_requests_blocked_phone on public.consultation_requests;
drop trigger consultation_requests_blocked on public.consultation_requests;

drop function public.get_my_blocks();
drop function public.unblock_person(uuid);
drop function public.block_person(uuid, uuid, uuid);
drop function app_private.check_block_on_case_share();
drop function app_private.check_block_on_phone_sharing();
drop function app_private.check_block_on_request();
drop policy lawyer_public_profiles_hide_blocked on public.lawyer_public_profiles;
drop function app_private.i_blocked(uuid);
drop function app_private.blocked_between(uuid, uuid);
drop table public.blocks;

drop function app_private.require_terms();
drop function public.has_accepted_terms();
drop function public.record_terms_acceptance(text);
drop table public.terms_acceptances;
drop function app_private.current_terms_version();
end;
$undo$;
