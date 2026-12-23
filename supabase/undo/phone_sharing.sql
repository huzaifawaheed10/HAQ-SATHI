-- Takes phone_sharing.sql out again. One statement: all of it, or nothing.
--
-- It first switches off every number that is shared, because after this nobody
-- can see in the app that it is, and closing a case no longer stops it. Saved
-- numbers, requests and cases stay as they are.
--
-- Afterwards mark it as undone, so that the next `supabase db push` applies it
-- again: supabase migration repair --status reverted <version>
do $$
begin
  update public.consultation_requests
  set citizen_phone_share_withdrawn_at =
        case when citizen_shares_phone then now() else citizen_phone_share_withdrawn_at end,
      citizen_shares_phone = false,
      lawyer_phone_share_withdrawn_at =
        case when lawyer_shares_phone then now() else lawyer_phone_share_withdrawn_at end,
      lawyer_shares_phone = false
  where citizen_shares_phone or lawyer_shares_phone;

  drop trigger cases_stop_phone_sharing on app_private.cases;
  drop function app_private.stop_phone_sharing_with_case();
  drop function public.start_my_phone_sharing(uuid);
  drop function public.get_my_phone_sharing(uuid);
  drop function app_private.accepted_request_is_open(uuid);
  alter table public.consultation_requests
    drop constraint consultation_requests_phone_share_accepted;
end;
$$;
