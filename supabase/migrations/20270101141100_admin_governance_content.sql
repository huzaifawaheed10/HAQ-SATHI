-- Admin overview, license-review detail, report queue, and article/helpline
-- governance (FR-27, FR-29, FR-37 to FR-40). Every function requires an active
-- administrator with current consent; content changes are audited.

create function app_private.require_admin()
returns uuid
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
  return (select auth.uid());
end;
$$;
revoke all on function app_private.require_admin() from public, anon, authenticated;

-- Traceability to the official document, and an Urdu title for Urdu screens.
alter table public.article_versions
  add column title_ur text,
  add column source_file text,
  add column amendment_label text;
comment on column public.article_versions.source_file is
  'File name of the official document the exact text was taken from.';
comment on column public.article_versions.amendment_label is
  'Constitutional amendment the source document is current to.';
create unique index article_versions_one_published_idx
  on public.article_versions (article_no)
  where status = 'published';

-- Counts only: no names, question text, request text or fees.
create function public.admin_get_overview()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app_private.require_admin();
  return jsonb_build_object(
    'lawyers_by_status', (select coalesce(jsonb_object_agg(grouped.status, grouped.total), '{}'::jsonb)
      from (select credentials.status::text as status, count(*) as total
        from app_private.lawyer_credentials as credentials group by 1) as grouped),
    'open_reports', (select count(*) from public.reports as report where report.status = 'open'),
    'requests_by_status', (select coalesce(jsonb_object_agg(grouped.status, grouped.total), '{}'::jsonb)
      from (select request_record.status::text as status, count(*) as total
        from public.consultation_requests as request_record group by 1) as grouped),
    'saved_questions', (select count(*) from public.question_history),
    'saved_questions_last_7_days', (select count(*) from public.question_history as question
      where question.created_at >= now() - interval '7 days'),
    'verified_lawyers_by_city', (select coalesce(jsonb_agg(jsonb_build_object(
        'city', grouped.city, 'lawyers', grouped.total
      ) order by grouped.total desc, grouped.city), '[]'::jsonb)
      from (select btrim(lawyer.city) as city, count(*) as total
        from public.lawyer_public_profiles as lawyer
        join app_private.lawyer_credentials as credentials
          on credentials.lawyer_user_id = lawyer.user_id
        where credentials.status = 'verified' group by 1) as grouped),
    'most_matched_articles', (select coalesce(jsonb_agg(jsonb_build_object(
        'article_no', grouped.article_no, 'questions', grouped.total
      ) order by grouped.total desc, grouped.article_no), '[]'::jsonb)
      from (select upper(article.article_no) as article_no, count(*) as total
        from public.question_history as question
        cross join lateral unnest(question.matched_article_nos) as article(article_no)
        group by 1 order by 2 desc, 1 limit 10) as grouped)
  );
end;
$$;

-- FR-38: a pending applicant's draft profile is not in the public directory.
create function public.admin_get_lawyer_application_detail(p_lawyer_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_detail jsonb;
begin
  perform app_private.require_admin();
  select jsonb_build_object(
    'lawyer_user_id', credentials.lawyer_user_id,
    'display_name', lawyer.display_name,
    'city', lawyer.city,
    'bio', lawyer.bio,
    'education', lawyer.education,
    'experience_years', lawyer.experience_years,
    'office_address', lawyer.office_address,
    'case_highlights', lawyer.case_highlights,
    'practice_areas', (select coalesce(jsonb_agg(area.name_en order by area.name_en), '[]'::jsonb)
      from public.lawyer_practice_areas as link
      join public.practice_areas as area on area.id = link.practice_area_id
      where link.lawyer_user_id = credentials.lawyer_user_id),
    'courts', (select coalesce(jsonb_agg(court.court_name order by court.court_name), '[]'::jsonb)
      from public.lawyer_courts as court
      where court.lawyer_user_id = credentials.lawyer_user_id),
    'languages', (select coalesce(jsonb_agg(language.language_code order by language.language_code), '[]'::jsonb)
      from public.lawyer_languages as language
      where language.lawyer_user_id = credentials.lawyer_user_id),
    'status', credentials.status,
    'bar_council', credentials.bar_council,
    'submitted_license', credentials.submitted_license,
    'verified_license', credentials.verified_license,
    'rejection_reason', credentials.rejection_reason,
    'suspension_reason', credentials.suspension_reason,
    'submitted_at', credentials.submitted_at,
    'reviewed_at', credentials.reviewed_at
  ) into v_detail
  from app_private.lawyer_credentials as credentials
  join public.lawyer_public_profiles as lawyer on lawyer.user_id = credentials.lawyer_user_id
  where credentials.lawyer_user_id = p_lawyer_user_id;
  if v_detail is null then
    raise exception using errcode = '55000', message = 'Lawyer application not found';
  end if;
  return v_detail;
end;
$$;

-- The reported lawyer's name and undismissed report count support manual review.
-- The count never triggers an action. The reporter is not identified here.
create function public.admin_get_reports(
  p_status public.report_status default 'open',
  p_limit integer default 50
)
returns table (
  report_id uuid,
  lawyer_id uuid,
  lawyer_name text,
  lawyer_status text,
  lawyer_undismissed_reports bigint,
  reason text,
  details text,
  status public.report_status,
  resolution_reason text,
  created_at timestamptz,
  reviewed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app_private.require_admin();
  if p_limit is null or p_limit not between 1 and 100 then
    raise exception using errcode = '22023', message = 'Limit must be between 1 and 100';
  end if;
  return query
  select report.id, report.lawyer_id, lawyer.display_name, credentials.status::text,
    (select count(*) from public.reports as other
      where other.lawyer_id = report.lawyer_id and other.status <> 'dismissed'),
    report.reason, report.details, report.status, report.resolution_reason,
    report.created_at, report.reviewed_at
  from public.reports as report
  join public.profiles as lawyer on lawyer.user_id = report.lawyer_id
  left join app_private.lawyer_credentials as credentials
    on credentials.lawyer_user_id = report.lawyer_id
  where p_status is null or report.status = p_status
  order by report.created_at desc, report.id desc
  limit p_limit;
end;
$$;

-- Admins revise summaries only. The exact official text, source and title are
-- copied from the base version, so this path cannot alter constitutional text.
create function public.admin_revise_article_summary(
  p_article_no text,
  p_base_version integer,
  p_summary_en text,
  p_summary_ur text,
  p_keywords_en text[],
  p_keywords_ur text[]
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := app_private.require_admin();
  v_version integer;
begin
  if char_length(btrim(coalesce(p_summary_en, ''))) not between 1 and 8000
     or char_length(btrim(coalesce(p_summary_ur, ''))) not between 1 and 8000
     or p_keywords_en is null or p_keywords_ur is null
     or cardinality(p_keywords_en) > 100 or cardinality(p_keywords_ur) > 100
     or array_position(p_keywords_en, null) is not null
     or array_position(p_keywords_ur, null) is not null then
    raise exception using errcode = '22023', message = 'Invalid article summary or keywords';
  end if;
  -- Serialize version numbering and publication for one article.
  perform pg_advisory_xact_lock(hashtextextended('haqsathi.article.' || p_article_no, 0));

  select max(article.version) + 1 into v_version
  from public.article_versions as article
  where article.article_no = p_article_no;
  insert into public.article_versions (
    article_no, version, title, title_ur, official_text, summary_en, summary_ur,
    keywords_en, keywords_ur, source_url, source_file, source_page, amendment_label
  )
  select base.article_no, v_version, base.title, base.title_ur, base.official_text,
    btrim(p_summary_en), btrim(p_summary_ur), p_keywords_en, p_keywords_ur,
    base.source_url, base.source_file, base.source_page, base.amendment_label
  from public.article_versions as base
  where base.article_no = p_article_no and base.version = p_base_version;
  if not found then
    raise exception using errcode = '55000', message = 'Base article version not found';
  end if;

  insert into app_private.audit_events (actor_id, action, target_type, target_id)
  values (v_actor_id, 'article_summary_revised', 'article', p_article_no || '/v' || v_version);
  return v_version;
end;
$$;

-- Records the actual legal reviewer and review date. The prior published
-- version is withdrawn in the same transaction and kept as history.
create function public.admin_publish_article_version(
  p_article_no text,
  p_version integer,
  p_reviewer_name text,
  p_reviewed_on date
)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := app_private.require_admin();
  v_article public.article_versions%rowtype;
begin
  if char_length(btrim(coalesce(p_reviewer_name, ''))) not between 1 and 160
     or p_reviewed_on is null
     or p_reviewed_on > (now() at time zone 'Asia/Karachi')::date then
    raise exception using errcode = '22023', message = 'The legal reviewer and a past review date are required';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('haqsathi.article.' || p_article_no, 0));

  select article.* into v_article
  from public.article_versions as article
  where article.article_no = p_article_no and article.version = p_version
  for update;
  if not found or v_article.status not in ('draft', 'reviewed') then
    raise exception using errcode = '55000', message = 'Article version is not awaiting publication';
  end if;
  if char_length(btrim(coalesce(v_article.source_file, ''))) = 0
     or v_article.source_page is null
     or char_length(btrim(coalesce(v_article.amendment_label, ''))) = 0 then
    raise exception using errcode = '55000', message = 'Article version lacks its official source reference';
  end if;

  update public.article_versions
  set status = 'withdrawn'
  where article_no = p_article_no and status = 'published';
  update public.article_versions
  set status = 'published',
      reviewer_name = btrim(p_reviewer_name),
      reviewed_at = p_reviewed_on::timestamp at time zone 'Asia/Karachi',
      published_at = now()
  where article_no = p_article_no and version = p_version;

  insert into app_private.audit_events (actor_id, action, target_type, target_id)
  values (v_actor_id, 'article_published', 'article', p_article_no || '/v' || p_version);
  return now();
end;
$$;

create function public.admin_withdraw_article(p_article_no text, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := app_private.require_admin();
  v_version integer;
begin
  if char_length(btrim(coalesce(p_reason, ''))) not between 1 and 1000 then
    raise exception using errcode = '22023', message = 'A withdrawal reason is required';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('haqsathi.article.' || p_article_no, 0));
  update public.article_versions
  set status = 'withdrawn'
  where article_no = p_article_no and status = 'published'
  returning version into v_version;
  if not found then
    raise exception using errcode = '55000', message = 'Article has no published version';
  end if;
  insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
  values (v_actor_id, 'article_withdrawn', 'article', p_article_no || '/v' || v_version, btrim(p_reason));
end;
$$;

-- A null ID creates a helpline. p_verified is the admin's statement that the
-- current values were checked against source_url; only verified rows can be active.
create function public.admin_save_helpline(
  p_helpline_id uuid,
  p_name_en text,
  p_name_ur text,
  p_phone text,
  p_jurisdiction text,
  p_source_url text,
  p_verified boolean,
  p_active boolean
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := app_private.require_admin();
  v_helpline_id uuid := p_helpline_id;
begin
  if char_length(btrim(coalesce(p_name_en, ''))) not between 1 and 160
     or char_length(btrim(coalesce(p_name_ur, ''))) not between 1 and 160
     or btrim(coalesce(p_phone, '')) !~ '^[+]?[0-9][0-9 -]{1,30}[0-9]$'
     or char_length(btrim(coalesce(p_jurisdiction, ''))) not between 1 and 160
     or btrim(coalesce(p_source_url, '')) !~ '^https?://[^[:space:]]+$'
     or p_verified is null or p_active is null
     or (p_active and not p_verified) then
    raise exception using errcode = '22023', message = 'Invalid helpline, or active without verification';
  end if;

  if v_helpline_id is null then
    insert into public.helplines (
      name_en, name_ur, phone, jurisdiction, source_url, verified_at, active
    ) values (
      btrim(p_name_en), btrim(p_name_ur), btrim(p_phone), btrim(p_jurisdiction),
      btrim(p_source_url), case when p_verified then now() end, p_active
    ) returning id into v_helpline_id;
  else
    update public.helplines
    set name_en = btrim(p_name_en), name_ur = btrim(p_name_ur), phone = btrim(p_phone),
        jurisdiction = btrim(p_jurisdiction), source_url = btrim(p_source_url),
        verified_at = case when p_verified then now() end, active = p_active
    where id = v_helpline_id;
    if not found then
      raise exception using errcode = '55000', message = 'Helpline not found';
    end if;
  end if;

  insert into app_private.audit_events (actor_id, action, target_type, target_id)
  values (v_actor_id, case when p_helpline_id is null then 'helpline_added' else 'helpline_updated' end,
    'helpline', v_helpline_id::text);
  return v_helpline_id;
end;
$$;

revoke all on function public.admin_get_overview() from public, anon;
revoke all on function public.admin_get_lawyer_application_detail(uuid) from public, anon;
revoke all on function public.admin_get_reports(public.report_status, integer) from public, anon;
revoke all on function public.admin_revise_article_summary(text, integer, text, text, text[], text[])
  from public, anon;
revoke all on function public.admin_publish_article_version(text, integer, text, date) from public, anon;
revoke all on function public.admin_withdraw_article(text, text) from public, anon;
revoke all on function public.admin_save_helpline(uuid, text, text, text, text, text, boolean, boolean)
  from public, anon;
grant execute on function public.admin_get_overview() to authenticated;
grant execute on function public.admin_get_lawyer_application_detail(uuid) to authenticated;
grant execute on function public.admin_get_reports(public.report_status, integer) to authenticated;
grant execute on function public.admin_revise_article_summary(text, integer, text, text, text[], text[])
  to authenticated;
grant execute on function public.admin_publish_article_version(text, integer, text, date) to authenticated;
grant execute on function public.admin_withdraw_article(text, text) to authenticated;
grant execute on function public.admin_save_helpline(uuid, text, text, text, text, text, boolean, boolean)
  to authenticated;
