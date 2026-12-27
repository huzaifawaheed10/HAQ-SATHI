-- Takes request_gaps.sql out again. One statement: all of it, or nothing.
--
-- Requests that were cancelled stay cancelled.
--
-- Afterwards mark it as undone, so that the next `supabase db push` applies it
-- again: supabase migration repair --status reverted <version>
do $undo$
begin
drop trigger lawyer_credentials_end_own_requests on app_private.lawyer_credentials;
drop function app_private.end_new_lawyer_requests();
drop function public.get_my_request_citizens();
drop function public.cancel_consultation_request(uuid);
drop trigger consultation_requests_name on public.consultation_requests;
drop function app_private.require_name_for_request();
drop trigger consultation_requests_one_open on public.consultation_requests;
drop function app_private.check_new_consultation_request();
end;
$undo$;
