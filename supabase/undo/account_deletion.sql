-- Takes account_deletion.sql out again. One statement: all of it, or nothing.
-- Deleted accounts do not come back. It refuses, and changes nothing, while a
-- record still carries the random id of a deleted account.
--
-- Afterwards mark it as undone: supabase migration repair --status reverted
-- <version>
do $$
begin
  drop function public.admin_get_former_suspensions();
  drop function public.delete_my_account();
  drop function app_private.purge_departed_records();
  drop table app_private.departed_suspensions;
  drop table app_private.departed_accounts;

  alter table public.consultation_requests
    add constraint consultation_requests_lawyer_id_fkey
    foreign key (lawyer_id) references auth.users (id) on delete restrict;
  alter table public.case_shares
    add constraint case_shares_case_identity_fk
    foreign key (case_id, lawyer_user_id, citizen_id)
    references app_private.cases (id, lawyer_id, selected_citizen_id) on delete restrict;
  alter table public.case_updates
    add constraint case_updates_assigned_lawyer_fk
    foreign key (case_id, lawyer_user_id)
    references app_private.cases (id, lawyer_id) on delete restrict;
  alter table public.reports
    add constraint reports_reporter_id_fkey
    foreign key (reporter_id) references auth.users (id) on delete restrict,
    add constraint reports_lawyer_id_fkey
    foreign key (lawyer_id) references auth.users (id) on delete restrict,
    add constraint reports_reviewed_by_fkey
    foreign key (reviewed_by) references auth.users (id) on delete restrict;
  alter table app_private.audit_events
    add constraint audit_events_actor_id_fkey
    foreign key (actor_id) references auth.users (id) on delete restrict;
  alter table app_private.lawyer_credentials
    add constraint lawyer_credentials_reviewed_by_fkey
    foreign key (reviewed_by) references auth.users (id) on delete restrict;
end;
$$;
