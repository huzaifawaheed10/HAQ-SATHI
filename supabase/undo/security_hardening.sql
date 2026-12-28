-- Takes security_hardening.sql out again. One statement: all of it, or nothing.
-- It changes no data: names, requests, reports and numbers stay as they are.
--
-- Afterwards mark it as undone, so that the next `supabase db push` applies it
-- again: supabase migration repair --status reverted <version>
do $$
begin
  drop trigger profiles_keep_reviewed_lawyer_name on public.profiles;
  drop trigger consultation_requests_limit on public.consultation_requests;
  drop trigger reports_limit on public.reports;
  drop function app_private.keep_reviewed_lawyer_name();
  drop function app_private.limit_consultation_requests();
  drop function app_private.limit_reports();
  alter table app_private.user_contacts
    drop constraint user_contacts_phone_characters,
    drop constraint user_contacts_emergency_phone_characters;
end;
$$;
