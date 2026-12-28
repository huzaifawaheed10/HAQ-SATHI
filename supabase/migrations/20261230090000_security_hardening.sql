-- Three rules that the server keeps itself, whatever the app sends. They do not
-- depend on each other.
--
-- The app says in its own words when a name cannot be changed, and when a limit
-- is reached (code PT429).
--
-- Tests: security_hardening_test.sql. To take it out again:
-- supabase/undo/security_hardening.sql.

-- 1. The name a licence was checked for stays. From the application on, only the
-- owner of the database can change it, after checking it, in the SQL editor.
-- That also holds for a name that was left empty. A rejected applicant can
-- correct it and apply again.
create or replace function app_private.keep_reviewed_lawyer_name()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is not null
     and new.display_name is distinct from old.display_name
     and exists (
       select 1
       from app_private.lawyer_credentials as credentials
       where credentials.lawyer_user_id = new.user_id
         and credentials.status in ('pending', 'verified', 'suspended')
     ) then
    raise exception using errcode = '42501',
      message = 'The name cannot be changed after a licence application';
  end if;
  return new;
end;
$$;

revoke all on function app_private.keep_reviewed_lawyer_name()
  from public, anon, authenticated;
create trigger profiles_keep_reviewed_lawyer_name
  before update of display_name on public.profiles
  for each row execute function app_private.keep_reviewed_lawyer_name();

-- 2. Limits, so that one account cannot flood the lawyers or the
-- administrators. PT429 makes the API answer "429 Too Many Requests".
--
-- The checks run after the insert. A request that is sent again with the key
-- of one that arrived inserts nothing, so it is still confirmed.
create or replace function app_private.limit_consultation_requests()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Requests sent at the same moment wait here, so that each one is counted.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('haqsathi.requests.' || new.citizen_id::text, 0)
  );
  if (
    select count(*)
    from public.consultation_requests as request_record
    where request_record.citizen_id = new.citizen_id
      and request_record.created_at > now() - interval '24 hours'
  ) > 10 then
    raise exception using errcode = 'PT429', message = 'Too many requests';
  end if;
  return null;
end;
$$;

revoke all on function app_private.limit_consultation_requests()
  from public, anon, authenticated;
create trigger consultation_requests_limit
  after insert on public.consultation_requests
  for each row execute function app_private.limit_consultation_requests();

create or replace function app_private.limit_reports()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('haqsathi.reports.' || new.reporter_id::text, 0)
  );
  if (
    select count(*)
    from public.reports as report
    where report.reporter_id = new.reporter_id
      and report.created_at > now() - interval '24 hours'
  ) > 10 or (
    select count(*)
    from public.reports as report
    where report.reporter_id = new.reporter_id
      and report.lawyer_id = new.lawyer_id
      and report.status = 'open'
  ) > 3 then
    raise exception using errcode = 'PT429', message = 'Too many reports';
  end if;
  return null;
end;
$$;

revoke all on function app_private.limit_reports() from public, anon, authenticated;
create trigger reports_limit
  after insert on public.reports
  for each row execute function app_private.limit_reports();

-- 3. A phone number holds only what a number is written with, as the app
-- already asks (CitizenProfile.validPhone). Rows that exist are not checked
-- until they change.
alter table app_private.user_contacts
  add constraint user_contacts_phone_characters check (
    phone is null or phone ~ '^\+?[0-9٠-٩۰-۹ ()-]+$'
  ) not valid,
  add constraint user_contacts_emergency_phone_characters check (
    emergency_phone is null or emergency_phone ~ '^\+?[0-9٠-٩۰-۹ ()-]+$'
  ) not valid;
