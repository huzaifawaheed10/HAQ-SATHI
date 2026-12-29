-- What the screens of the design need and the database did not have: the choice
-- to share the own number if the lawyer accepts, ratings, voice notes, photos of bar cards, counted questions, helplines and article
-- reviews that an administrator keeps, red flags, and a summary of the log.
--
-- supabase/undo/design_features.sql takes it out again.

-- 1. When a lawyer accepts -----------------------------------------------------

-- The time of acceptance stays when the request ends: whoever was accepted once
-- can rate the lawyer. The citizen can say while sending that the own number is
-- shared if the lawyer accepts. Until then it is not shared: a request that is
-- not accepted still cannot hold a shared number.
alter table public.consultation_requests
  add column accepted_at timestamptz,
  add column citizen_shares_phone_if_accepted boolean not null default false;
update public.consultation_requests
set accepted_at = decided_at
where status = 'accepted';

create function app_private.request_accepted()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.status = 'accepted' and new.accepted_at is null then
    new.accepted_at := coalesce(new.decided_at, now());
    if new.citizen_shares_phone_if_accepted then
      new.citizen_shares_phone := true;
    end if;
  end if;
  return new;
end;
$$;
create trigger consultation_requests_accepted
  before insert or update of status on public.consultation_requests
  for each row execute function app_private.request_accepted();

-- p_citizen_shares_phone is now this choice. The rest is as before.
create or replace function public.submit_consultation_request(
  p_lawyer_id uuid,
  p_purpose public.consultation_purpose,
  p_description text,
  p_citizen_shares_phone boolean,
  p_idempotency_key uuid,
  p_article_numbers text[] default array[]::text[]
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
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
    citizen_id, lawyer_id, purpose, description, citizen_shares_phone_if_accepted,
    idempotency_key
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
       or v_existing.citizen_shares_phone_if_accepted
         is distinct from p_citizen_shares_phone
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
$$;

-- 2. Ratings ------------------------------------------------------------------

-- The profile keeps the sum and the number, so that the list of lawyers can be
-- filtered and sorted by the average. Nobody can write them: the grants for
-- this table name the columns that a lawyer edits.
alter table public.lawyer_public_profiles
  add column rating_count integer not null default 0,
  add column rating_sum integer not null default 0,
  add column rating_average numeric(3, 2) generated always as (
    case when rating_count = 0 then null
      else round(rating_sum::numeric / rating_count, 2) end
  ) stored,
  add column cases_handled integer not null default 0,
  add constraint lawyer_public_profiles_rating check (
    rating_count >= 0 and rating_sum between rating_count and rating_count * 5
  ),
  add constraint lawyer_public_profiles_cases_handled check (cases_handled >= 0);

-- Goes with the account of either person.
create table public.lawyer_ratings (
  citizen_id uuid not null references auth.users (id) on delete cascade,
  lawyer_id uuid not null references auth.users (id) on delete cascade,
  stars smallint not null,
  rated_at timestamptz not null default now(),
  primary key (citizen_id, lawyer_id),
  constraint lawyer_ratings_stars check (stars between 1 and 5)
);
create index lawyer_ratings_lawyer_idx on public.lawyer_ratings (lawyer_id);
alter table public.lawyer_ratings enable row level security;
revoke all on table public.lawyer_ratings from public, anon, authenticated;
grant select on table public.lawyer_ratings to authenticated;
create policy lawyer_ratings_select_own on public.lawyer_ratings
  for select to authenticated
  using (citizen_id = (select auth.uid()));

create function app_private.count_ratings()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_lawyer_id uuid := case when tg_op = 'DELETE' then old.lawyer_id else new.lawyer_id end;
begin
  -- Ratings that come at the same moment wait here, so that each one counts.
  perform 1
  from public.lawyer_public_profiles as profile
  where profile.user_id = v_lawyer_id
  for update;
  update public.lawyer_public_profiles as profile
  set rating_count = rated.number, rating_sum = rated.total
  from (
    select count(*)::integer as number, coalesce(sum(rating.stars), 0)::integer as total
    from public.lawyer_ratings as rating
    where rating.lawyer_id = v_lawyer_id
  ) as rated
  where profile.user_id = v_lawyer_id;
  return null;
end;
$$;
create trigger lawyer_ratings_count
  after insert or delete on public.lawyer_ratings
  for each row execute function app_private.count_ratings();

create function public.rate_lawyer(p_request_id uuid, p_stars integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_citizen_id uuid := (select auth.uid());
  v_lawyer_id uuid;
begin
  if v_citizen_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if not app_private.has_active_role('citizen')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active citizen account with current consent required';
  end if;
  if p_stars is null or p_stars not between 1 and 5 then
    raise exception using errcode = '22023', message = 'A rating has one to five stars';
  end if;

  select request_record.lawyer_id into v_lawyer_id
  from public.consultation_requests as request_record
  where request_record.id = p_request_id
    and request_record.citizen_id = v_citizen_id
    and request_record.accepted_at is not null;
  -- Locked before the rating is written, like in the trigger above. A lawyer
  -- who deleted the account has no profile any more.
  perform 1
  from public.lawyer_public_profiles as profile
  where profile.user_id = v_lawyer_id
  for update;
  if not found then
    raise exception using errcode = '42501',
      message = 'Only a lawyer who accepted your request can be rated';
  end if;

  insert into public.lawyer_ratings (citizen_id, lawyer_id, stars)
  values (v_citizen_id, v_lawyer_id, p_stars)
  on conflict do nothing;
  if not found then
    raise exception using errcode = 'PT409', message = 'You rated this lawyer already';
  end if;
end;
$$;

-- How many cases a lawyer keeps in HaqSathi.
create function app_private.count_cases()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_lawyer_id uuid := case when tg_op = 'DELETE' then old.lawyer_id else new.lawyer_id end;
begin
  perform 1
  from public.lawyer_public_profiles as profile
  where profile.user_id = v_lawyer_id
  for update;
  update public.lawyer_public_profiles as profile
  set cases_handled = (
    select count(*)
    from app_private.cases as case_record
    where case_record.lawyer_id = v_lawyer_id
  )
  where profile.user_id = v_lawyer_id;
  return null;
end;
$$;
create trigger cases_count
  after insert or delete on app_private.cases
  for each row execute function app_private.count_cases();
update public.lawyer_public_profiles as profile
set cases_handled = counted.number
from (
  select case_record.lawyer_id, count(*)::integer as number
  from app_private.cases as case_record
  group by case_record.lawyer_id
) as counted
where counted.lawyer_id = profile.user_id;

-- 3. Voice notes and photos of bar cards --------------------------------------

-- Both are private. The first folder in the name of a file is the account that
-- it belongs to. A file is never written over: a new one gets a new name.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('voice-notes', 'voice-notes', false, 1048576, array['audio/mp4']),
  ('bar-cards', 'bar-cards', false, 2097152, array['image/jpeg']);

-- One voice note for each case. The client hears it like an update that was
-- shared: also after the lawyer stopped sharing, but no new one then.
create table public.case_voice_notes (
  case_id uuid primary key,
  lawyer_user_id uuid not null,
  object_path text not null unique,
  seconds smallint not null,
  visible_to_client boolean not null,
  added_at timestamptz not null default now(),
  constraint case_voice_notes_seconds check (seconds between 1 and 60),
  constraint case_voice_notes_assigned_lawyer_fk foreign key (case_id, lawyer_user_id)
    references app_private.cases (id, lawyer_id) on delete cascade
);
alter table public.case_voice_notes enable row level security;
revoke all on table public.case_voice_notes from public, anon, authenticated;
grant select on table public.case_voice_notes to authenticated;
create policy case_voice_notes_select_visible_participant on public.case_voice_notes
  for select to authenticated
  using ((select app_private.can_read_case_update(case_id, lawyer_user_id, visible_to_client)));

create trigger case_voice_notes_blocked
  after insert or update of object_path on public.case_voice_notes
  for each row when (new.visible_to_client)
  execute function app_private.check_block_on_case_share();
create trigger case_voice_notes_terms
  after insert or update of object_path on public.case_voice_notes
  for each row when (new.visible_to_client)
  execute function app_private.require_terms();

alter table app_private.lawyer_credentials
  add column bar_card_path text,
  add constraint lawyer_credentials_bar_card_path check (
    bar_card_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}\.jpg$'
  );

-- A lawyer adds a voice note to an own case that is not closed.
create function app_private.can_add_voice_note(p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/[0-9a-f-]{36}\.m4a$'
    and split_part(p_name, '/', 1) = (select auth.uid())::text
    and app_private.has_verified_active_lawyer()
    and app_private.has_current_consent()
    and exists (
      select 1
      from app_private.cases as case_record
      where case_record.id::text = split_part(p_name, '/', 2)
        and case_record.lawyer_id = (select auth.uid())
        and case_record.stage <> 'closed'
    )
    and (
      select count(*)
      from storage.objects as file
      where file.bucket_id = 'voice-notes'
        and split_part(file.name, '/', 1) = split_part(p_name, '/', 1)
        and split_part(file.name, '/', 2) = split_part(p_name, '/', 2)
    ) < 5;
$$;

-- The client the case is shared with hears the voice note of the case.
create function app_private.can_hear_voice_note(p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.case_voice_notes as note
    where note.object_path = p_name
      and app_private.can_read_case_update(
        note.case_id, note.lawyer_user_id, note.visible_to_client
      )
  );
$$;

-- An applicant adds a photo before the application is sent, or sent again.
create function app_private.can_add_bar_card(p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}\.jpg$'
    and split_part(p_name, '/', 1) = (select auth.uid())::text
    and app_private.has_active_role('citizen')
    and app_private.has_current_consent()
    and not exists (
      select 1
      from app_private.lawyer_credentials as credentials
      where credentials.lawyer_user_id = (select auth.uid())
        and credentials.status <> 'rejected'
    )
    and (
      select count(*)
      from storage.objects as file
      where file.bucket_id = 'bar-cards'
        and split_part(file.name, '/', 1) = split_part(p_name, '/', 1)
    ) < 5;
$$;

create policy haqsathi_voice_notes_add on storage.objects
  for insert to authenticated
  with check (bucket_id = 'voice-notes' and app_private.can_add_voice_note(name));
create policy haqsathi_voice_notes_read on storage.objects
  for select to authenticated
  using (bucket_id = 'voice-notes' and app_private.can_hear_voice_note(name));
create policy haqsathi_bar_cards_add on storage.objects
  for insert to authenticated
  with check (bucket_id = 'bar-cards' and app_private.can_add_bar_card(name));
create policy haqsathi_bar_cards_read on storage.objects
  for select to authenticated
  using (
    bucket_id = 'bar-cards'
    and (select app_private.has_active_role('admin'))
    and (select app_private.has_current_consent())
  );
-- The owner sees and deletes the own files at any time, also while suspended.
create policy haqsathi_own_files_read on storage.objects
  for select to authenticated
  using (
    bucket_id in ('voice-notes', 'bar-cards')
    and split_part(name, '/', 1) = (select auth.uid())::text
  );
create policy haqsathi_own_files_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id in ('voice-notes', 'bar-cards')
    and split_part(name, '/', 1) = (select auth.uid())::text
  );

-- Names the uploaded file as the voice note of the case. Returns the file that
-- it replaces, for the app to delete.
create function public.save_case_voice_note(
  p_case_id uuid,
  p_object_path text,
  p_seconds integer
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_lawyer_id uuid := (select auth.uid());
  v_citizen_id uuid;
  v_before text;
begin
  if not app_private.lock_verified_active_lawyer(v_lawyer_id) then
    raise exception using errcode = '42501', message = 'Verified active lawyer with current consent required';
  end if;
  if p_case_id is null or p_object_path is null
     or p_seconds is null or p_seconds not between 1 and 60
     or not starts_with(p_object_path, v_lawyer_id::text || '/' || p_case_id::text || '/') then
    raise exception using errcode = '22023', message = 'Invalid voice note';
  end if;
  perform 1
  from app_private.cases as case_record
  where case_record.id = p_case_id
    and case_record.lawyer_id = v_lawyer_id
    and case_record.stage <> 'closed'
  for update;
  if not found then
    raise exception using errcode = '42501', message = 'Open case not found';
  end if;
  if not exists (
    select 1
    from storage.objects as file
    where file.bucket_id = 'voice-notes' and file.name = p_object_path
  ) then
    raise exception using errcode = '55000', message = 'Upload the voice note first';
  end if;

  select share.citizen_id into v_citizen_id
  from public.case_shares as share
  where share.case_id = p_case_id
    and share.withdrawn_at is null;
  select note.object_path into v_before
  from public.case_voice_notes as note
  where note.case_id = p_case_id;
  insert into public.case_voice_notes (
    case_id, lawyer_user_id, object_path, seconds, visible_to_client
  ) values (
    p_case_id, v_lawyer_id, p_object_path, p_seconds, v_citizen_id is not null
  )
  on conflict (case_id) do update
  set object_path = excluded.object_path,
      seconds = excluded.seconds,
      visible_to_client = excluded.visible_to_client,
      added_at = now();

  -- One notice is enough for a new case with a voice note.
  if v_citizen_id is not null and not exists (
    select 1
    from public.notifications as notice
    where notice.recipient_id = v_citizen_id
      and notice.related_id = p_case_id
      and notice.read_at is null
  ) then
    insert into public.notifications (recipient_id, kind, related_id)
    values (v_citizen_id, 'case_update_shared', p_case_id);
  end if;
  return nullif(v_before, p_object_path);
end;
$$;

-- Takes the voice note away from the case, also while suspended. Returns its
-- file, for the app to delete.
create function public.remove_case_voice_note(p_case_id uuid)
returns text
language sql
security definer
set search_path = ''
as $$
  delete from public.case_voice_notes as note
  where note.case_id = p_case_id
    and note.lawyer_user_id = (select auth.uid())
  returning note.object_path;
$$;

-- 4. The application of a lawyer ----------------------------------------------

-- With what the administrator compares: the city, the main area, the education,
-- and a photo of the bar card if the applicant added one. What an older app
-- does not send stays as it is.
drop function public.submit_lawyer_application(text, text, text);
create function public.submit_lawyer_application(
  p_full_name text,
  p_submitted_license text,
  p_bar_council text,
  p_education text default null,
  p_bar_card_path text default null,
  p_city text default null,
  p_practice_area_id bigint default null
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
  if not app_private.is_full_name(p_full_name) then
    raise exception using errcode = '22023', message = 'A full name is required';
  end if;
  if char_length(btrim(coalesce(p_submitted_license, ''))) not between 1 and 120
     or char_length(btrim(coalesce(p_bar_council, ''))) not between 1 and 160
     or char_length(btrim(p_education)) not between 1 and 300
     or char_length(btrim(p_city)) not between 1 and 120 then
    raise exception using errcode = '22023', message = 'Invalid license application';
  end if;
  if p_practice_area_id is not null and not exists (
    select 1
    from public.practice_areas as area
    where area.id = p_practice_area_id and area.is_active
  ) then
    raise exception using errcode = '22023', message = 'Unknown practice area';
  end if;
  if p_bar_card_path is not null and (
    not starts_with(p_bar_card_path, v_user_id::text || '/')
    or not exists (
      select 1
      from storage.objects as file
      where file.bucket_id = 'bar-cards' and file.name = p_bar_card_path
    )
  ) then
    raise exception using errcode = '22023', message = 'Upload the photo of the bar card first';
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
  set display_name = btrim(p_full_name),
      city = coalesce(btrim(p_city), city)
  where user_id = v_user_id;

  insert into app_private.lawyer_credentials (
    lawyer_user_id, submitted_license, bar_council, status, rejection_reason,
    suspension_reason, reviewed_by, reviewed_at, verified_license, submitted_at,
    bar_card_path
  ) values (
    v_user_id, btrim(p_submitted_license), btrim(p_bar_council), 'pending', null,
    null, null, null, null, now(), p_bar_card_path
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
      submitted_at = now(),
      bar_card_path = excluded.bar_card_path;

  insert into public.lawyer_public_profiles as listed (
    user_id, display_name, education, city
  )
  select profile.user_id, profile.display_name, btrim(p_education), btrim(p_city)
  from public.profiles as profile
  where profile.user_id = v_user_id
  on conflict (user_id) do update
  set display_name = excluded.display_name,
      education = coalesce(excluded.education, listed.education),
      city = coalesce(excluded.city, listed.city);

  if p_practice_area_id is not null then
    delete from public.lawyer_practice_areas as chosen
    where chosen.lawyer_user_id = v_user_id
      and chosen.practice_area_id <> p_practice_area_id;
    insert into public.lawyer_practice_areas (lawyer_user_id, practice_area_id)
    values (v_user_id, p_practice_area_id)
    on conflict do nothing;
  end if;
end;
$$;

drop function public.get_my_lawyer_application();
create function public.get_my_lawyer_application()
returns table (
  status text,
  submitted_license text,
  verified_license text,
  bar_council text,
  rejection_reason text,
  suspension_reason text,
  submitted_at timestamptz,
  reviewed_at timestamptz,
  education text,
  bar_card_path text,
  practice_area_id bigint
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    credentials.status::text,
    credentials.submitted_license,
    credentials.verified_license,
    credentials.bar_council,
    credentials.rejection_reason,
    credentials.suspension_reason,
    credentials.submitted_at,
    credentials.reviewed_at,
    listed.education,
    credentials.bar_card_path,
    (
      select min(chosen.practice_area_id)
      from public.lawyer_practice_areas as chosen
      where chosen.lawyer_user_id = credentials.lawyer_user_id
    )
  from app_private.lawyer_credentials as credentials
  left join public.lawyer_public_profiles as listed
    on listed.user_id = credentials.lawyer_user_id
  where credentials.lawyer_user_id = (select auth.uid());
$$;

-- With what the administrator compares: the education, the areas and courts of
-- the profile, and the photo of the bar card.
drop function public.admin_get_lawyer_applications(text);
create function public.admin_get_lawyer_applications(p_status text default 'pending')
returns table (
  lawyer_user_id uuid,
  display_name text,
  city text,
  submitted_license text,
  verified_license text,
  bar_council text,
  status text,
  rejection_reason text,
  suspension_reason text,
  submitted_at timestamptz,
  reviewed_at timestamptz,
  education text,
  areas_en text[],
  areas_ur text[],
  courts text[],
  bar_card_path text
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
    credentials.reviewed_at,
    listed.education,
    coalesce(areas.en, '{}'::text[]),
    coalesce(areas.ur, '{}'::text[]),
    array(
      select court.court_name
      from public.lawyer_courts as court
      where court.lawyer_user_id = credentials.lawyer_user_id
      order by court.court_name
    ),
    credentials.bar_card_path
  from app_private.lawyer_credentials as credentials
  join public.profiles as profile on profile.user_id = credentials.lawyer_user_id
  left join public.lawyer_public_profiles as listed
    on listed.user_id = credentials.lawyer_user_id
  left join lateral (
    select array_agg(area.name_en order by area.id) as en,
      array_agg(area.name_ur order by area.id) as ur
    from public.lawyer_practice_areas as chosen
    join public.practice_areas as area on area.id = chosen.practice_area_id
    where chosen.lawyer_user_id = credentials.lawyer_user_id
  ) as areas on true
  where p_status = 'all' or credentials.status::text = p_status
  order by credentials.submitted_at;
end;
$$;

-- 5. Questions ----------------------------------------------------------------

-- The app saves the questions of a citizen again. Two counters say how many
-- questions there were and which articles they matched, for each day, without
-- the person or the words. They stay when a citizen deletes the history. The
-- counter of opened articles is not needed any more.
drop function public.count_article_opening(text);
drop function public.admin_get_article_openings();
drop table app_private.article_openings;

create table app_private.question_counts (
  asked_on date primary key,
  questions integer not null,
  constraint question_counts_questions check (questions > 0)
);
create table app_private.article_searches (
  article_no text not null,
  searched_on date not null,
  searches integer not null,
  primary key (article_no, searched_on),
  constraint article_searches_article_no check (
    article_no ~ '^(8|9|1[0-9]|2[0-8])[A-Z]?$'
  ),
  constraint article_searches_searches check (searches > 0)
);
alter table app_private.question_counts enable row level security;
alter table app_private.article_searches enable row level security;
revoke all on table
  app_private.question_counts,
  app_private.article_searches
from public, anon, authenticated;

insert into app_private.question_counts (asked_on, questions)
select (question.created_at at time zone 'Asia/Karachi')::date, count(*)
from public.question_history as question
group by 1;
insert into app_private.article_searches (article_no, searched_on, searches)
select upper(btrim(matched.article_no)),
  (question.created_at at time zone 'Asia/Karachi')::date, count(distinct question.id)
from public.question_history as question
cross join unnest(question.matched_article_nos) as matched (article_no)
group by 1, 2;

-- A question that was asked without internet is saved later, with its own time.
-- The app chooses its id, so that a second try cannot save it twice.
grant insert (id, created_at) on public.question_history to authenticated;

create function app_private.keep_question_time()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.created_at := least(
    greatest(coalesce(new.created_at, now()), now() - interval '60 days'), now()
  );
  return new;
end;
$$;
create trigger question_history_time
  before insert on public.question_history
  for each row execute function app_private.keep_question_time();

create function app_private.count_question()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_day date := (new.created_at at time zone 'Asia/Karachi')::date;
begin
  -- Questions of the same moment wait here, so that each one is counted.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('haqsathi.questions.' || new.citizen_id::text, 0)
  );
  if (
    select count(*)
    from public.question_history as question
    where question.citizen_id = new.citizen_id
      and question.created_at > now() - interval '24 hours'
  ) > 100 then
    raise exception using errcode = 'PT429', message = 'Too many questions';
  end if;

  insert into app_private.question_counts as counted (asked_on, questions)
  values (v_day, 1)
  on conflict (asked_on) do update
  set questions = counted.questions + 1;
  insert into app_private.article_searches as counted (article_no, searched_on, searches)
  select distinct upper(btrim(matched.article_no)), v_day, 1
  from unnest(new.matched_article_nos) as matched (article_no)
  on conflict (article_no, searched_on) do update
  set searches = counted.searches + 1;
  return null;
end;
$$;
create trigger question_history_count
  after insert on public.question_history
  for each row execute function app_private.count_question();

-- The ten articles that questions matched most in the last 30 days. One with
-- fewer than five is left out, so that a number never points to one person.
create function public.admin_get_searched_articles()
returns table (article_no text, searches bigint)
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

  return query
  select counted.article_no, sum(counted.searches)
  from app_private.article_searches as counted
  where counted.searched_on > (now() at time zone 'Asia/Karachi')::date - 30
  group by counted.article_no
  having sum(counted.searches) >= 5
  order by sum(counted.searches) desc, counted.article_no
  limit 10;
end;
$$;

-- As before, with the questions from the counter.
create or replace function public.admin_get_overview_counts()
returns table (
  open_reports bigint,
  verified_lawyers bigint,
  verified_lawyers_by_city jsonb,
  questions_asked bigint,
  questions_this_week bigint,
  requests_by_status jsonb
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  -- A week starts on Monday at midnight in Pakistan.
  v_week_start date := date_trunc('week', now() at time zone 'Asia/Karachi')::date;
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
    (select coalesce(sum(counted.questions), 0)::bigint
     from app_private.question_counts as counted),
    (select coalesce(sum(counted.questions), 0)::bigint
     from app_private.question_counts as counted
     where counted.asked_on >= v_week_start),
    (select jsonb_object_agg(by_status.name, by_status.requests) from by_status);
end;
$$;

-- 6. Reports and the log ------------------------------------------------------

-- Lawyers who were reported by three or more people. Dismissed reports do not
-- count, and one person counts once.
create function public.admin_get_flagged_lawyers()
returns table (lawyer_id uuid, reporters bigint)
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

  return query
  select report.lawyer_id, count(distinct report.reporter_id)
  from public.reports as report
  where report.status <> 'dismissed'
  group by report.lawyer_id
  having count(distinct report.reporter_id) >= 3;
end;
$$;

-- Days and weeks of Pakistan. A week starts on Monday.
create function public.admin_get_log_summary()
returns table (approvals_today bigint, rejections_today bigint, suspensions_this_week bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_now timestamp := now() at time zone 'Asia/Karachi';
begin
  if not app_private.has_active_role('admin')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active administrator with current consent required';
  end if;

  return query
  select
    count(*) filter (
      where event.action = 'lawyer_application_approve'
        and event.occurred_at >= date_trunc('day', v_now) at time zone 'Asia/Karachi'
    ),
    count(*) filter (
      where event.action = 'lawyer_application_reject'
        and event.occurred_at >= date_trunc('day', v_now) at time zone 'Asia/Karachi'
    ),
    count(*) filter (where event.action in ('lawyer_suspended', 'citizen_suspended'))
  from app_private.audit_events as event
  where event.occurred_at >= date_trunc('week', v_now) at time zone 'Asia/Karachi';
end;
$$;

-- 7. Helplines and article reviews --------------------------------------------

-- 15 has two characters. A note says when a number is not answered.
alter table public.helplines
  drop constraint helplines_phone_length,
  add constraint helplines_phone_length check (
    char_length(btrim(phone)) between 2 and 40
  ),
  add column note_en text,
  add column note_ur text,
  add constraint helplines_note_length check (
    char_length(btrim(note_en)) between 1 and 160
    and char_length(btrim(note_ur)) between 1 and 160
  );

-- The two numbers of the Emergency Guide. README.md names the sources.
insert into public.helplines (
  name_en, name_ur, phone, jurisdiction, source_url, note_en, note_ur,
  verified_at, active, created_at
) values
  ('Ministry of Human Rights', 'وزارت انسانی حقوق', '1099', 'Pakistan',
    'https://www.mohr.gov.pk/Detail/YWRiYjU0NzktMGE2Zi00NDYyLTljNzktMTA2N2M2MjBlZWZl',
    'Free legal advice. Not open at night.', 'مفت قانونی مشورہ۔ رات کو بند ہوتی ہے۔',
    '2026-12-24 12:00:00+05', true, '2026-12-24 12:00:00+05'),
  ('Police emergency', 'پولیس ایمرجنسی', '15', 'Pakistan',
    'https://www.islamabadpolice.gov.pk/initiatives/-mergency-elplines', null, null,
    '2026-12-24 12:00:00+05', true, '2026-12-24 12:01:00+05');

-- An administrator adds a helpline, or changes the one with p_id, after
-- checking the number with its source.
create function public.admin_save_helpline(
  p_id uuid,
  p_name_en text,
  p_name_ur text,
  p_phone text,
  p_jurisdiction text,
  p_source_url text,
  p_note_en text default null,
  p_note_ur text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid := p_id;
begin
  if not app_private.has_active_role('admin')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active administrator with current consent required';
  end if;
  if char_length(btrim(coalesce(p_name_en, ''))) not between 1 and 120
     or char_length(btrim(coalesce(p_name_ur, ''))) not between 1 and 120
     or btrim(coalesce(p_phone, '')) !~ '^\+?[0-9][0-9 -]{1,20}$'
     or char_length(btrim(coalesce(p_jurisdiction, ''))) not between 1 and 120
     or btrim(coalesce(p_source_url, '')) !~ '^https://[^[:space:]]{4,}$'
     or char_length(btrim(p_source_url)) > 400
     or num_nulls(nullif(btrim(p_note_en), ''), nullif(btrim(p_note_ur), '')) = 1 then
    raise exception using errcode = '22023', message = 'Invalid helpline';
  end if;

  if v_id is null then
    insert into public.helplines (
      name_en, name_ur, phone, jurisdiction, source_url, note_en, note_ur,
      verified_at, active
    ) values (
      btrim(p_name_en), btrim(p_name_ur), btrim(p_phone), btrim(p_jurisdiction),
      btrim(p_source_url), nullif(btrim(p_note_en), ''), nullif(btrim(p_note_ur), ''),
      now(), true
    ) returning id into v_id;
  else
    update public.helplines
    set name_en = btrim(p_name_en),
        name_ur = btrim(p_name_ur),
        phone = btrim(p_phone),
        jurisdiction = btrim(p_jurisdiction),
        source_url = btrim(p_source_url),
        note_en = nullif(btrim(p_note_en), ''),
        note_ur = nullif(btrim(p_note_ur), ''),
        verified_at = now(),
        active = true
    where id = v_id;
    if not found then
      raise exception using errcode = '55000', message = 'Helpline not found';
    end if;
  end if;

  insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
  values ((select auth.uid()),
    case when p_id is null then 'helpline_added' else 'helpline_changed' end,
    'helpline', v_id::text, btrim(p_name_en) || ' ' || btrim(p_phone));
  return v_id;
end;
$$;

create function public.admin_remove_helpline(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
begin
  if not app_private.has_active_role('admin')
     or not app_private.has_current_consent() then
    raise exception using errcode = '42501', message = 'Active administrator with current consent required';
  end if;
  delete from public.helplines
  where id = p_id
  returning name_en || ' ' || phone into v_name;
  if v_name is null then
    raise exception using errcode = '55000', message = 'Helpline not found';
  end if;
  insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
  values ((select auth.uid()), 'helpline_removed', 'helpline', p_id::text, v_name);
end;
$$;

-- Who reviewed the summary of an article, and when. text_hash is the SHA-256 of
-- the text that was reviewed: the app shows a changed text as not reviewed.
create table public.article_reviews (
  article_no text primary key,
  reviewer_name text not null,
  reviewed_on date not null,
  text_hash text not null,
  recorded_at timestamptz not null default now(),
  constraint article_reviews_article_no check (
    article_no ~ '^(8|9|1[0-9]|2[0-8])[A-Z]?$'
  ),
  constraint article_reviews_reviewer_name check (
    char_length(btrim(reviewer_name)) between 3 and 120
  ),
  constraint article_reviews_text_hash check (text_hash ~ '^[0-9a-f]{64}$')
);
alter table public.article_reviews enable row level security;
revoke all on table public.article_reviews from public, anon, authenticated;
grant select on table public.article_reviews to anon, authenticated;
create policy article_reviews_read on public.article_reviews
  for select to anon, authenticated
  using (true);

create function public.admin_save_article_review(
  p_article_no text,
  p_reviewer_name text,
  p_reviewed_on date,
  p_text_hash text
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
  if coalesce(p_article_no, '') !~ '^(8|9|1[0-9]|2[0-8])[A-Z]?$'
     or char_length(btrim(coalesce(p_reviewer_name, ''))) not between 3 and 120
     or p_reviewed_on is null
     or p_reviewed_on > (now() at time zone 'Asia/Karachi')::date
     or coalesce(p_text_hash, '') !~ '^[0-9a-f]{64}$' then
    raise exception using errcode = '22023', message = 'Invalid article review';
  end if;

  insert into public.article_reviews (article_no, reviewer_name, reviewed_on, text_hash)
  values (p_article_no, btrim(p_reviewer_name), p_reviewed_on, p_text_hash)
  on conflict (article_no) do update
  set reviewer_name = excluded.reviewer_name,
      reviewed_on = excluded.reviewed_on,
      text_hash = excluded.text_hash,
      recorded_at = now();
  insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
  values ((select auth.uid()), 'article_review_recorded', 'article', p_article_no,
    btrim(p_reviewer_name));
end;
$$;

create function public.admin_remove_article_review(p_article_no text)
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
  delete from public.article_reviews where article_no = p_article_no;
  if not found then
    raise exception using errcode = '55000', message = 'Article review not found';
  end if;
  insert into app_private.audit_events (actor_id, action, target_type, target_id)
  values ((select auth.uid()), 'article_review_removed', 'article', p_article_no);
end;
$$;

-- 8. Deleting an account ------------------------------------------------------

-- As before, but the files go first: only the app can delete those, through the
-- file storage. Ratings and voice notes go with the rows they belong to.
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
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

  -- Only the storage deletes files. This comes after the check above, so that
  -- none goes while the account stays.
  if exists (
    select 1
    from storage.objects as file
    where file.bucket_id in ('voice-notes', 'bar-cards')
      and split_part(file.name, '/', 1) = v_user_id::text
  ) then
    raise exception using errcode = 'PT409', message = 'Delete the files of this account first';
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
$$;

-- Grants ----------------------------------------------------------------------

revoke all on function
  app_private.request_accepted(),
  app_private.count_ratings(),
  app_private.count_cases(),
  app_private.keep_question_time(),
  app_private.count_question(),
  app_private.can_add_voice_note(text),
  app_private.can_hear_voice_note(text),
  app_private.can_add_bar_card(text)
from public, anon, authenticated;
-- The rules of the file storage ask these.
grant execute on function
  app_private.can_add_voice_note(text),
  app_private.can_hear_voice_note(text),
  app_private.can_add_bar_card(text)
to authenticated;

revoke all on function
  public.rate_lawyer(uuid, integer),
  public.save_case_voice_note(uuid, text, integer),
  public.remove_case_voice_note(uuid),
  public.submit_lawyer_application(text, text, text, text, text, text, bigint),
  public.get_my_lawyer_application(),
  public.admin_get_lawyer_applications(text),
  public.admin_get_searched_articles(),
  public.admin_get_flagged_lawyers(),
  public.admin_get_log_summary(),
  public.admin_save_helpline(uuid, text, text, text, text, text, text, text),
  public.admin_remove_helpline(uuid),
  public.admin_save_article_review(text, text, date, text),
  public.admin_remove_article_review(text)
from public, anon;
grant execute on function
  public.rate_lawyer(uuid, integer),
  public.save_case_voice_note(uuid, text, integer),
  public.remove_case_voice_note(uuid),
  public.submit_lawyer_application(text, text, text, text, text, text, bigint),
  public.get_my_lawyer_application(),
  public.admin_get_lawyer_applications(text),
  public.admin_get_searched_articles(),
  public.admin_get_flagged_lawyers(),
  public.admin_get_log_summary(),
  public.admin_save_helpline(uuid, text, text, text, text, text, text, text),
  public.admin_remove_helpline(uuid),
  public.admin_save_article_review(text, text, date, text),
  public.admin_remove_article_review(text)
to authenticated;
