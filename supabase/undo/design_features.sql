-- Takes design_features.sql out again. One statement: all of it, or nothing.
-- The ratings, voice notes, counted questions, helplines and article reviews are
-- deleted. The files must go first: only the file storage can delete those, so
-- empty the buckets voice-notes and bar-cards in the dashboard before.
--
-- Afterwards mark it as undone: supabase migration repair --status reverted
-- <version>
do $undo$
begin
if exists (
  select 1 from storage.objects where bucket_id in ('voice-notes', 'bar-cards')
) then
  raise exception 'Empty the buckets voice-notes and bar-cards first';
end if;
drop policy haqsathi_voice_notes_add on storage.objects;
drop policy haqsathi_voice_notes_read on storage.objects;
drop policy haqsathi_bar_cards_add on storage.objects;
drop policy haqsathi_bar_cards_read on storage.objects;
drop policy haqsathi_own_files_read on storage.objects;
drop policy haqsathi_own_files_delete on storage.objects;
perform set_config('storage.allow_delete_query', 'true', true);
delete from storage.buckets where id in ('voice-notes', 'bar-cards');

drop function public.admin_remove_article_review(text);
drop function public.admin_save_article_review(text, text, date, text);
drop table public.article_reviews;
drop function public.admin_remove_helpline(uuid);
drop function public.admin_save_helpline(uuid, text, text, text, text, text, text, text);
delete from public.helplines;
alter table public.helplines
  drop constraint helplines_note_length,
  drop column note_en,
  drop column note_ur,
  drop constraint helplines_phone_length,
  add constraint helplines_phone_length check (char_length(btrim(phone)) between 3 and 40);
drop function public.admin_get_log_summary();
drop function public.admin_get_flagged_lawyers();
drop function public.admin_get_searched_articles();

drop trigger question_history_count on public.question_history;
drop trigger question_history_time on public.question_history;
drop function app_private.count_question();
drop function app_private.keep_question_time();
revoke insert (id, created_at) on public.question_history from authenticated;
drop table app_private.article_searches;
drop table app_private.question_counts;

drop function public.remove_case_voice_note(uuid);
drop function public.save_case_voice_note(uuid, text, integer);
drop function app_private.can_add_bar_card(text);
drop function app_private.can_hear_voice_note(text);
drop function app_private.can_add_voice_note(text);
drop table public.case_voice_notes;

drop trigger cases_count on app_private.cases;
drop function app_private.count_cases();
drop function public.rate_lawyer(uuid, integer);
drop table public.lawyer_ratings;
drop function app_private.count_ratings();
alter table public.lawyer_public_profiles
  drop constraint lawyer_public_profiles_rating,
  drop constraint lawyer_public_profiles_cases_handled,
  drop column rating_average,
  drop column rating_sum,
  drop column rating_count,
  drop column cases_handled;
drop trigger consultation_requests_accepted on public.consultation_requests;
drop function app_private.request_accepted();
alter table public.consultation_requests
  drop column accepted_at,
  drop column citizen_shares_phone_if_accepted;

drop function public.submit_lawyer_application(text, text, text, text, text, text, bigint);
drop function public.get_my_lawyer_application();
drop function public.admin_get_lawyer_applications(text);
alter table app_private.lawyer_credentials drop column bar_card_path;

create table app_private.article_openings (
  article_no text not null
    check (article_no ~ '^(8|9|1[0-9]|2[0-8])[A-Z]?$'),
  opened_on date not null,
  openings integer not null check (openings between 1 and 200),
  primary key (article_no, opened_on)
);
alter table app_private.article_openings enable row level security;
revoke all on table app_private.article_openings from public, anon, authenticated;

-- As the migrations before it left these.
CREATE OR REPLACE FUNCTION public.submit_lawyer_application(p_full_name text, p_submitted_license text, p_bar_council text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
  if not app_private.is_full_name(p_full_name) then
    raise exception using errcode = '22023', message = 'A full name is required';
  end if;
  if char_length(btrim(coalesce(p_submitted_license, ''))) not between 1 and 120
     or char_length(btrim(coalesce(p_bar_council, ''))) not between 1 and 160 then
    raise exception using errcode = '22023', message = 'Invalid license application';
  end if;

  -- Of two calls at the same moment, the second waits here and then finds the
  -- application of the first.
  perform from public.profiles as profile
  where profile.user_id = v_user_id
  for update;

  select credentials.status into v_status
  from app_private.lawyer_credentials as credentials
  where credentials.lawyer_user_id = v_user_id
  for update;

  if v_status in ('pending', 'verified', 'suspended') then
    raise exception using errcode = '23505', message = 'Application cannot be submitted in its current state';
  end if;

  update public.profiles
  set display_name = btrim(p_full_name)
  where user_id = v_user_id;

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
$function$;

CREATE OR REPLACE FUNCTION public.get_my_lawyer_application()
 RETURNS TABLE(status text, submitted_license text, verified_license text, bar_council text, rejection_reason text, suspension_reason text, submitted_at timestamp with time zone, reviewed_at timestamp with time zone)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.admin_get_lawyer_applications(p_status text DEFAULT 'pending'::text)
 RETURNS TABLE(lawyer_user_id uuid, display_name text, city text, submitted_license text, verified_license text, bar_council text, status text, rejection_reason text, suspension_reason text, submitted_at timestamp with time zone, reviewed_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.count_article_opening(p_article_no text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not app_private.has_active_role('citizen')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active citizen account with current consent required';
  end if;
  if p_article_no is null
     or p_article_no !~ '^(8|9|1[0-9]|2[0-8])[A-Z]?$' then
    raise exception using errcode = '22023', message = 'Unknown article';
  end if;

  insert into app_private.article_openings as counted (article_no, opened_on, openings)
  values (p_article_no, (now() at time zone 'Asia/Karachi')::date, 1)
  on conflict (article_no, opened_on) do update
  set openings = counted.openings + 1
  where counted.openings < 200;
end;
$function$;

CREATE OR REPLACE FUNCTION public.admin_get_article_openings()
 RETURNS TABLE(article_no text, openings bigint)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not app_private.has_active_role('admin')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active administrator with current consent required';
  end if;

  return query
  select counted.article_no, sum(counted.openings)
  from app_private.article_openings as counted
  where counted.opened_on > (now() at time zone 'Asia/Karachi')::date - 30
  group by counted.article_no
  having sum(counted.openings) >= 5
  order by sum(counted.openings) desc, counted.article_no
  limit 10;
end;
$function$;

CREATE OR REPLACE FUNCTION public.submit_consultation_request(p_lawyer_id uuid, p_purpose consultation_purpose, p_description text, p_citizen_shares_phone boolean, p_idempotency_key uuid, p_article_numbers text[] DEFAULT ARRAY[]::text[])
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_citizen_id uuid := (select auth.uid());
  v_request_id uuid;
  v_existing public.consultation_requests%rowtype;
  v_articles text[];
  v_existing_articles text[];
begin
  if v_citizen_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if not app_private.has_active_role('citizen')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active citizen account with current consent required';
  end if;
  if p_lawyer_id is null or p_purpose is null or p_idempotency_key is null
     or p_citizen_shares_phone is null
     or char_length(btrim(coalesce(p_description, ''))) not between 1 and 2000 then
    raise exception using errcode = '22023', message = 'Invalid consultation request';
  end if;
  if not app_private.article_numbers_valid(coalesce(p_article_numbers, array[]::text[])) then
    raise exception using errcode = '22023', message = 'Invalid article identifiers';
  end if;

  select coalesce(
    array_agg(normalized.article_no order by normalized.article_no),
    array[]::text[]
  ) into v_articles
  from (
    select distinct upper(btrim(article.article_no)) as article_no
    from unnest(coalesce(p_article_numbers, array[]::text[])) as article(article_no)
  ) as normalized;
  insert into public.consultation_requests (
    citizen_id, lawyer_id, purpose, description, citizen_shares_phone, idempotency_key
  ) values (
    v_citizen_id, p_lawyer_id, p_purpose, btrim(p_description),
    p_citizen_shares_phone, p_idempotency_key
  )
  on conflict (citizen_id, idempotency_key) do nothing
  returning id into v_request_id;

  if v_request_id is null then
    select request_record.* into v_existing
    from public.consultation_requests as request_record
    where request_record.citizen_id = v_citizen_id
      and request_record.idempotency_key = p_idempotency_key;
    select coalesce(array_agg(article.article_no order by article.article_no), array[]::text[])
      into v_existing_articles
    from public.request_articles as article
    where article.request_id = v_existing.id;

    if v_existing.lawyer_id is distinct from p_lawyer_id
       or v_existing.purpose is distinct from p_purpose
       or v_existing.description is distinct from btrim(p_description)
       or v_existing.citizen_shares_phone is distinct from p_citizen_shares_phone
       or v_existing_articles is distinct from v_articles then
      raise exception using errcode = '22023', message = 'Idempotency key reused with different request data';
    end if;
    return v_existing.id;
  end if;

  if not app_private.lock_verified_active_lawyer(p_lawyer_id) then
    raise exception using errcode = '42501', message = 'Selected lawyer is not accepting requests';
  end if;
  if not exists (
    select 1
    from public.lawyer_public_profiles as lawyer
    where lawyer.user_id = p_lawyer_id
      and lawyer.available
      and app_private.is_publicly_visible_lawyer(lawyer.user_id)
  ) then
    raise exception using errcode = '42501', message = 'Selected lawyer is not accepting requests';
  end if;

  insert into public.request_articles (request_id, article_no)
  select v_request_id, article.article_no
  from unnest(v_articles) as article(article_no);

  insert into public.notifications (recipient_id, kind, related_id)
  values (p_lawyer_id, 'consultation_received', v_request_id);
  return v_request_id;
end;
$function$;

CREATE OR REPLACE FUNCTION public.admin_get_overview_counts()
 RETURNS TABLE(open_reports bigint, verified_lawyers bigint, verified_lawyers_by_city jsonb, questions_asked bigint, questions_this_week bigint, requests_by_status jsonb)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  -- A week starts on Monday at midnight in Pakistan.
  v_week_start timestamptz :=
    date_trunc('week', now() at time zone 'Asia/Karachi') at time zone 'Asia/Karachi';
begin
  if not app_private.has_active_role('admin')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active administrator with current consent required';
  end if;

  return query
  with verified as (
    -- One spelling for "Peshawar", "peshawar" and " Peshawar ".
    select nullif(initcap(btrim(profile.city)), '') as city
    from app_private.lawyer_credentials as credentials
    join app_private.account_roles as account_role
      on account_role.user_id = credentials.lawyer_user_id
    left join public.lawyer_public_profiles as profile
      on profile.user_id = credentials.lawyer_user_id
    where credentials.status = 'verified'
      and account_role.role = 'lawyer'
      and account_role.is_active
  ),
  by_city as (
    select verified.city, count(*) as lawyers
    from verified
    group by verified.city
  ),
  by_status as (
    select status.name::text as name, count(request.id) as requests
    from unnest(enum_range(null::public.consultation_status)) as status (name)
    left join public.consultation_requests as request
      on request.status = status.name
    group by status.name
  )
  select
    (select count(*) from public.reports as report where report.status = 'open'),
    (select count(*) from verified),
    (select coalesce(
       jsonb_agg(
         jsonb_build_object('city', by_city.city, 'lawyers', by_city.lawyers)
         order by by_city.lawyers desc, by_city.city nulls last
       ),
       '[]'::jsonb
     ) from by_city),
    (select count(*) from public.question_history),
    (select count(*) from public.question_history as question
     where question.created_at >= v_week_start),
    (select jsonb_object_agg(by_status.name, by_status.requests) from by_status);
end;
$function$;

CREATE OR REPLACE FUNCTION public.delete_my_account()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_user_id uuid := (select auth.uid());
  v_gone uuid := pg_catalog.gen_random_uuid();
  v_credentials app_private.lawyer_credentials%rowtype;
  v_role app_private.account_role;
  v_request record;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;

  -- The same order of locks as in suspension and the lawyer's work.
  select credentials.* into v_credentials
  from app_private.lawyer_credentials as credentials
  where credentials.lawyer_user_id = v_user_id
  for update;
  select account_role.role into v_role
  from app_private.account_roles as account_role
  where account_role.user_id = v_user_id
  for update;
  if not found then
    raise exception using errcode = '42501', message = 'Account is unavailable';
  end if;

  if v_role = 'admin' then
    -- Two administrators leaving at the same moment wait for each other here.
    perform pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended('haqsathi.delete_admin', 0)
    );
    if not exists (
      select 1
      from app_private.account_roles as other
      where other.role = 'admin' and other.is_active and other.user_id <> v_user_id
    ) then
      raise exception using errcode = '55000',
        message = 'The only administrator cannot delete the account';
    end if;
  end if;

  -- After a suspension the others know already.
  if app_private.is_active_contact_account(v_user_id) then
    perform app_private.tell_open_contacts(v_user_id);
  end if;

  perform app_private.purge_departed_records();
  insert into app_private.departed_accounts (id) values (v_gone);
  if v_credentials.status = 'suspended' then
    insert into app_private.departed_suspensions (
      id, bar_council, submitted_license, reason, suspended_at
    ) values (
      v_gone, v_credentials.bar_council, v_credentials.submitted_license,
      v_credentials.suspension_reason, v_credentials.reviewed_at
    );
  end if;

  -- As a lawyer: clients keep what was shared with them, and nothing else stays.
  update public.case_shares
  set lawyer_user_id = v_gone, withdrawn_at = coalesce(withdrawn_at, now())
  where lawyer_user_id = v_user_id;
  delete from public.case_updates
  where lawyer_user_id = v_user_id and not visible_to_client;
  update public.case_updates set lawyer_user_id = v_gone
  where lawyer_user_id = v_user_id;
  delete from app_private.case_private
  where case_id in (select id from app_private.cases where lawyer_id = v_user_id);
  delete from app_private.cases where lawyer_id = v_user_id;

  for v_request in
    select request_record.id, request_record.citizen_id, request_record.status
    from public.consultation_requests as request_record
    where request_record.lawyer_id = v_user_id
    order by request_record.id
    for update
  loop
    -- An accepted request stays accepted, as after a suspension, and no number
    -- stays shared on it.
    update public.consultation_requests
    set lawyer_id = v_gone,
        citizen_phone_share_withdrawn_at =
          case when citizen_shares_phone then now() else citizen_phone_share_withdrawn_at end,
        citizen_shares_phone = false,
        lawyer_phone_share_withdrawn_at =
          case when lawyer_shares_phone then now() else lawyer_phone_share_withdrawn_at end,
        lawyer_shares_phone = false
    where id = v_request.id;
    if v_request.status = 'sent' then
      update public.consultation_requests
      set status = 'cancelled', decided_at = now()
      where id = v_request.id;
      insert into public.notifications (recipient_id, kind, related_id)
      values (v_request.citizen_id, 'consultation_cancelled', v_request.id);
    end if;
  end loop;

  -- As a citizen: the lawyer's own case stays, without the link to this person,
  -- and says that the client left.
  delete from public.case_shares where citizen_id = v_user_id;
  update app_private.cases
  set accepted_request_id = null, selected_citizen_id = null, client_left = true
  where selected_citizen_id = v_user_id;
  delete from public.notifications
  where related_id in (
    select id from public.consultation_requests where citizen_id = v_user_id
  );
  delete from public.request_articles
  where request_id in (
    select id from public.consultation_requests where citizen_id = v_user_id
  );
  delete from public.consultation_requests where citizen_id = v_user_id;

  -- What stays for two years, without the person.
  update public.reports set reporter_id = v_gone where reporter_id = v_user_id;
  update public.reports set lawyer_id = v_gone where lawyer_id = v_user_id;
  update public.reports set reviewed_by = v_gone where reviewed_by = v_user_id;
  update app_private.audit_events set actor_id = v_gone where actor_id = v_user_id;
  update app_private.audit_events set target_id = v_gone::text
  where target_type = 'lawyer' and target_id = v_user_id::text;
  update app_private.lawyer_credentials set reviewed_by = v_gone
  where reviewed_by = v_user_id;

  delete from public.lawyer_public_profiles where user_id = v_user_id;
  delete from app_private.lawyer_credentials where lawyer_user_id = v_user_id;
  delete from public.notifications where recipient_id = v_user_id;
  delete from public.question_history where citizen_id = v_user_id;
  delete from public.consent_acceptances where user_id = v_user_id;
  delete from app_private.user_contacts where user_id = v_user_id;
  delete from app_private.account_roles where user_id = v_user_id;
  delete from public.profiles where user_id = v_user_id;
  delete from auth.users where id = v_user_id;
end;
$function$;

revoke all on function
  public.submit_lawyer_application(text, text, text),
  public.get_my_lawyer_application(),
  public.admin_get_lawyer_applications(text),
  public.count_article_opening(text),
  public.admin_get_article_openings()
from public, anon;
grant execute on function
  public.submit_lawyer_application(text, text, text),
  public.get_my_lawyer_application(),
  public.admin_get_lawyer_applications(text),
  public.count_article_opening(text),
  public.admin_get_article_openings()
to authenticated;
end;
$undo$;
