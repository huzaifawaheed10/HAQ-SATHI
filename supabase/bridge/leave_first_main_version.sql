-- For the hosted project that was set up with the app that main had until
-- 1 January 2027. It removes what only that app used, so that the migrations
-- after admin_moderation_audit can follow. Run it once, before them, and never
-- on another project. Accounts, profiles, consents, contacts, saved questions
-- and practice areas stay. It stops when a table that it drops has rows.
-- All of it is one statement: it happens as a whole or not at all.
do $$
declare
  v_function regprocedure;
begin
  if exists (select from public.guide_versions)
    or exists (select from app_private.closed_lawyer_records)
    or exists (select from public.article_versions)
    or exists (select from public.reports where reporter_id is null) then
    raise exception 'There is data that only the first version has. Look at it first.';
  end if;

-- account_deletion_guides
drop function public.admin_publish_guide(text, integer, text, date);
drop function public.admin_save_guide(text, jsonb, jsonb);
drop table public.guide_versions;
drop function public.admin_get_prior_closures(uuid);
drop function public.delete_my_account(text);
drop table app_private.closed_lawyer_records;
alter table public.reports alter column reporter_id set not null;

-- allow_short_helplines
alter table public.helplines
  drop constraint helplines_phone_length,
  add constraint helplines_phone_length check (char_length(btrim(phone)) between 3 and 40);

-- admin_governance_content
drop function public.admin_save_helpline(uuid, text, text, text, text, text, boolean, boolean);
drop function public.admin_withdraw_article(text, text);
drop function public.admin_publish_article_version(text, integer, text, date);
drop function public.admin_revise_article_summary(text, integer, text, text, text[], text[]);
drop function public.admin_get_reports(public.report_status, integer);
drop function public.admin_get_lawyer_application_detail(uuid);
drop function public.admin_get_overview();
drop function app_private.require_admin();
drop index public.article_versions_one_published_idx;
alter table public.article_versions
  drop column title_ur,
  drop column source_file,
  drop column amendment_label;

-- participant_access_earnings
drop function public.get_my_earnings(text);
drop function public.get_my_case_list();
drop function public.get_my_active_sharing();
drop function public.get_my_shared_cases();
  select oid::regprocedure into strict v_function
  from pg_catalog.pg_proc
  where proname = 'get_my_consultation_requests'
    and pronamespace = 'public'::regnamespace;
  execute 'drop function ' || v_function::text;
end;
$$;
