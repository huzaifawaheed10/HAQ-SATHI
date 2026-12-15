-- HaqSathi core relational model.
-- Draft only: do not apply to the hosted project before owner review.

create schema if not exists app_private;
revoke all on schema app_private from public, anon, authenticated;

create type app_private.account_role as enum ('citizen', 'lawyer', 'admin');
create type app_private.lawyer_application_status as enum (
  'pending',
  'verified',
  'rejected',
  'suspended'
);
create type app_private.payment_status as enum ('unpaid', 'paid', 'free');

create type public.consultation_purpose as enum (
  'emergency',
  'legal_issue',
  'consultation'
);
create type public.consultation_status as enum ('sent', 'accepted', 'declined', 'cancelled');
create type public.case_stage as enum (
  'filed',
  'hearing',
  'evidence',
  'arguments',
  'judgment',
  'closed'
);
create type public.content_status as enum (
  'draft',
  'reviewed',
  'published',
  'withdrawn'
);
create type public.report_status as enum ('open', 'dismissed', 'action_taken');
create type public.notification_kind as enum (
  'lawyer_application_decided',
  'consultation_received',
  'consultation_decided',
  'consultation_cancelled',
  'case_shared',
  'case_sharing_withdrawn',
  'case_stage_changed',
  'case_update_shared'
);

-- The six values are the full workflow scale, not a probability or outcome estimate.
create function app_private.case_stage_progress(p_stage public.case_stage)
returns smallint
language sql
immutable
strict
set search_path = ''
as $$
  select case p_stage
    when 'filed' then 0::smallint
    when 'hearing' then 20::smallint
    when 'evidence' then 40::smallint
    when 'arguments' then 60::smallint
    when 'judgment' then 80::smallint
    when 'closed' then 100::smallint
  end;
$$;

create or replace function app_private.article_numbers_valid(p_article_numbers text[])
returns boolean
language sql
immutable
strict
set search_path = ''
as $$
  select cardinality(p_article_numbers) between 0 and 40
    and not exists (
      select 1
      from unnest(p_article_numbers) as article(article_no)
      where article.article_no is null
        or article.article_no !~* '^(8|9|1[0-9]|2[0-8])[A-Za-z]?$'
    );
$$;

create table public.profiles (
  user_id uuid primary key references auth.users (id) on delete restrict,
  display_name text,
  city text,
  locale text not null default 'en' check (locale in ('en', 'ur')),
  updated_at timestamptz not null default now(),
  constraint profiles_display_name_length check (
    display_name is null or char_length(btrim(display_name)) between 1 and 120
  ),
  constraint profiles_city_length check (
    city is null or char_length(btrim(city)) between 1 and 120
  )
);

create table public.consent_acceptances (
  user_id uuid not null references auth.users (id) on delete restrict,
  consent_version text not null check (char_length(btrim(consent_version)) between 1 and 80),
  accepted_at timestamptz not null default now(),
  primary key (user_id, consent_version)
);

create table app_private.account_roles (
  user_id uuid primary key references auth.users (id) on delete restrict,
  role app_private.account_role not null default 'citizen',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table app_private.user_contacts (
  user_id uuid primary key references auth.users (id) on delete restrict,
  phone text,
  emergency_phone text,
  updated_at timestamptz not null default now(),
  constraint user_contacts_phone_length check (
    phone is null or char_length(btrim(phone)) between 3 and 32
  ),
  constraint user_contacts_emergency_phone_length check (
    emergency_phone is null or char_length(btrim(emergency_phone)) between 3 and 32
  )
);

create table public.lawyer_public_profiles (
  user_id uuid primary key references auth.users (id) on delete restrict,
  display_name text,
  bio text,
  city text,
  experience_years integer not null default 0 check (experience_years >= 0),
  consultation_fee_paisa bigint not null default 0 check (consultation_fee_paisa >= 0),
  available boolean not null default false,
  accepts_pro_bono boolean not null default false,
  education text,
  office_address text,
  office_hours text,
  office_latitude numeric(9, 6),
  office_longitude numeric(9, 6),
  office_pin_shared_at timestamptz,
  case_highlights text,
  is_listed boolean not null default false,
  updated_at timestamptz not null default now(),
  constraint lawyer_public_profiles_location_pair check (
    (office_latitude is null and office_longitude is null and office_pin_shared_at is null)
    or (office_latitude is not null and office_longitude is not null
      and office_pin_shared_at is not null)
  ),
  constraint lawyer_public_profiles_latitude_range check (
    office_latitude is null or office_latitude between -90 and 90
  ),
  constraint lawyer_public_profiles_longitude_range check (
    office_longitude is null or office_longitude between -180 and 180
  ),
  constraint lawyer_public_profiles_display_name_length check (
    display_name is null or char_length(btrim(display_name)) between 1 and 120
  ),
  constraint lawyer_public_profiles_bio_length check (
    bio is null or char_length(bio) <= 4000
  )
);

create table public.practice_areas (
  id bigint generated always as identity primary key,
  name_en text not null unique,
  name_ur text not null,
  is_active boolean not null default true,
  constraint practice_areas_name_length check (
    char_length(btrim(name_en)) between 1 and 80
    and char_length(btrim(name_ur)) between 1 and 120
  )
);

create table public.lawyer_practice_areas (
  lawyer_user_id uuid not null references public.lawyer_public_profiles (user_id) on delete cascade,
  practice_area_id bigint not null references public.practice_areas (id) on delete restrict,
  primary key (lawyer_user_id, practice_area_id)
);

create table public.lawyer_languages (
  lawyer_user_id uuid not null references public.lawyer_public_profiles (user_id) on delete cascade,
  language_code text not null check (language_code ~ '^[a-z]{2,3}(-[A-Z]{2})?$'),
  primary key (lawyer_user_id, language_code)
);

create table public.lawyer_courts (
  lawyer_user_id uuid not null references public.lawyer_public_profiles (user_id) on delete cascade,
  court_name text not null check (char_length(btrim(court_name)) between 1 and 160),
  primary key (lawyer_user_id, court_name)
);

create table app_private.lawyer_credentials (
  lawyer_user_id uuid primary key references auth.users (id) on delete restrict,
  submitted_license text not null,
  bar_council text not null,
  verified_license text,
  status app_private.lawyer_application_status not null default 'pending',
  rejection_reason text,
  suspension_reason text,
  reviewed_by uuid references auth.users (id) on delete restrict,
  reviewed_at timestamptz,
  submitted_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint lawyer_credentials_submitted_license_length check (
    char_length(btrim(submitted_license)) between 1 and 120
  ),
  constraint lawyer_credentials_bar_council_length check (
    char_length(btrim(bar_council)) between 1 and 160
  ),
  constraint lawyer_credentials_review_state check (
    (status = 'pending' and reviewed_by is null and reviewed_at is null
      and verified_license is null and rejection_reason is null and suspension_reason is null)
    or (status = 'rejected' and reviewed_by is not null and reviewed_at is not null
      and verified_license is null
      and char_length(btrim(coalesce(rejection_reason, ''))) between 1 and 1000
      and suspension_reason is null)
    or (status = 'verified' and reviewed_by is not null and reviewed_at is not null
      and char_length(btrim(coalesce(verified_license, ''))) between 1 and 120
      and lower(btrim(verified_license)) = lower(btrim(submitted_license))
      and rejection_reason is null and suspension_reason is null)
    or (status = 'suspended' and reviewed_by is not null and reviewed_at is not null
      and char_length(btrim(coalesce(verified_license, ''))) between 1 and 120
      and lower(btrim(verified_license)) = lower(btrim(submitted_license))
      and rejection_reason is null
      and char_length(btrim(coalesce(suspension_reason, ''))) between 1 and 1000)
  )
);

create unique index lawyer_credentials_active_license_unique_idx
  on app_private.lawyer_credentials (lower(btrim(bar_council)), lower(btrim(submitted_license)))
  where status in ('pending', 'verified', 'suspended');
create index lawyer_credentials_status_submitted_idx
  on app_private.lawyer_credentials (status, submitted_at);
create index lawyer_credentials_reviewed_by_idx
  on app_private.lawyer_credentials (reviewed_by)
  where reviewed_by is not null;

create table public.consultation_requests (
  id uuid primary key default gen_random_uuid(),
  citizen_id uuid not null references auth.users (id) on delete restrict,
  lawyer_id uuid not null references auth.users (id) on delete restrict,
  purpose public.consultation_purpose not null,
  description text not null,
  citizen_shares_phone boolean not null default false,
  lawyer_shares_phone boolean not null default false,
  citizen_phone_share_withdrawn_at timestamptz,
  lawyer_phone_share_withdrawn_at timestamptz,
  status public.consultation_status not null default 'sent',
  idempotency_key uuid not null,
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  constraint consultation_requests_description_length check (
    char_length(btrim(description)) between 1 and 2000
  ),
  constraint consultation_requests_distinct_participants check (citizen_id <> lawyer_id),
  constraint consultation_requests_decision_timestamp check (
    (status = 'sent' and decided_at is null)
    or (status in ('accepted', 'declined', 'cancelled') and decided_at is not null)
  ),
  constraint consultation_requests_phone_share_withdrawal check (
    (not citizen_shares_phone or citizen_phone_share_withdrawn_at is null)
    and (not lawyer_shares_phone or lawyer_phone_share_withdrawn_at is null)
  ),
  constraint consultation_requests_idempotency_unique unique (citizen_id, idempotency_key),
  constraint consultation_requests_participants_unique unique (id, lawyer_id, citizen_id)
);

create table public.request_articles (
  request_id uuid not null references public.consultation_requests (id) on delete restrict,
  article_no text not null check (article_no ~ '^(8|9|1[0-9]|2[0-8])[A-Za-z]?$'),
  primary key (request_id, article_no)
);

create table app_private.cases (
  id uuid primary key default gen_random_uuid(),
  lawyer_id uuid not null references auth.users (id) on delete restrict,
  accepted_request_id uuid,
  selected_citizen_id uuid,
  title text not null,
  court text not null,
  case_type text not null,
  stage public.case_stage not null default 'filed',
  hearing_at timestamptz,
  closed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  progress_percent smallint generated always as (
    app_private.case_stage_progress(stage)
  ) stored,
  constraint cases_title_length check (char_length(btrim(title)) between 1 and 200),
  constraint cases_court_length check (char_length(btrim(court)) between 1 and 160),
  constraint cases_type_length check (char_length(btrim(case_type)) between 1 and 120),
  constraint cases_client_pair check (
    (accepted_request_id is null and selected_citizen_id is null)
    or (accepted_request_id is not null and selected_citizen_id is not null)
  ),
  constraint cases_accepted_request_participants_fk foreign key (
    accepted_request_id, lawyer_id, selected_citizen_id
  ) references public.consultation_requests (id, lawyer_id, citizen_id) on delete restrict,
  constraint cases_lawyer_identity_unique unique (id, lawyer_id),
  constraint cases_share_identity_unique unique (id, lawyer_id, selected_citizen_id),
  constraint cases_closed_timestamp check (
    (stage = 'closed' and closed_at is not null)
    or (stage <> 'closed' and closed_at is null)
  )
);

create table app_private.case_private (
  case_id uuid primary key references app_private.cases (id) on delete restrict,
  client_name text not null,
  notes text,
  reminder_minutes integer,
  fee_amount_paisa bigint not null,
  payment_status app_private.payment_status not null default 'unpaid',
  paid_at timestamptz,
  constraint case_private_client_name_length check (
    char_length(btrim(client_name)) between 1 and 160
  ),
  constraint case_private_notes_length check (notes is null or char_length(notes) <= 12000),
  constraint case_private_reminder_minutes check (
    reminder_minutes is null or reminder_minutes between 0 and 10080
  ),
  constraint case_private_fee_status check (
    (payment_status = 'free' and fee_amount_paisa = 0 and paid_at is null)
    or (payment_status = 'unpaid' and fee_amount_paisa > 0 and paid_at is null)
    or (payment_status = 'paid' and fee_amount_paisa > 0 and paid_at is not null)
  )
);

create table public.case_shares (
  case_id uuid primary key,
  lawyer_user_id uuid not null,
  citizen_id uuid not null,
  title text not null,
  court text not null,
  stage public.case_stage not null,
  hearing_at timestamptz,
  progress_percent smallint generated always as (
    app_private.case_stage_progress(stage)
  ) stored,
  shared_at timestamptz not null default now(),
  withdrawn_at timestamptz,
  constraint case_shares_case_identity_fk foreign key (
    case_id, lawyer_user_id, citizen_id
  ) references app_private.cases (id, lawyer_id, selected_citizen_id) on delete restrict
);

create table public.case_updates (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null,
  lawyer_user_id uuid not null,
  body text not null,
  visible_to_client boolean not null default false,
  posted_at timestamptz not null default now(),
  constraint case_updates_body_length check (char_length(btrim(body)) between 1 and 4000),
  constraint case_updates_assigned_lawyer_fk foreign key (case_id, lawyer_user_id)
    references app_private.cases (id, lawyer_id) on delete restrict
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references auth.users (id) on delete restrict,
  kind public.notification_kind not null,
  related_id uuid,
  created_at timestamptz not null default now(),
  read_at timestamptz
);

create table public.question_history (
  id uuid primary key default gen_random_uuid(),
  citizen_id uuid not null references auth.users (id) on delete restrict,
  question text not null,
  matched_article_nos text[] not null default '{}'::text[],
  created_at timestamptz not null default now(),
  constraint question_history_question_length check (
    char_length(btrim(question)) between 1 and 4000
  ),
  constraint question_history_article_numbers_valid check (
    app_private.article_numbers_valid(matched_article_nos)
  )
);

create table public.article_versions (
  article_no text not null,
  version integer not null check (version > 0),
  title text not null,
  official_text text not null,
  summary_en text not null,
  summary_ur text not null,
  keywords_en text[] not null default '{}'::text[],
  keywords_ur text[] not null default '{}'::text[],
  source_url text not null,
  source_page integer,
  reviewer_name text,
  reviewed_at timestamptz,
  status public.content_status not null default 'draft',
  published_at timestamptz,
  created_at timestamptz not null default now(),
  primary key (article_no, version),
  constraint article_versions_article_no_format check (
    article_no ~ '^(8|9|1[0-9]|2[0-8])[A-Za-z]?$'
  ),
  constraint article_versions_source_page check (source_page is null or source_page > 0),
  constraint article_versions_publication_review check (
    status <> 'published'
    or (reviewer_name is not null and char_length(btrim(reviewer_name)) > 0
      and reviewed_at is not null and published_at is not null)
  )
);

create table public.helplines (
  id uuid primary key default gen_random_uuid(),
  name_en text not null,
  name_ur text not null,
  phone text not null,
  jurisdiction text not null,
  source_url text not null,
  verified_at timestamptz,
  active boolean not null default false,
  created_at timestamptz not null default now(),
  constraint helplines_phone_length check (char_length(btrim(phone)) between 3 and 40)
);

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references auth.users (id) on delete restrict,
  lawyer_id uuid not null references auth.users (id) on delete restrict,
  reason text not null check (char_length(btrim(reason)) between 1 and 120),
  details text,
  status public.report_status not null default 'open',
  resolution_reason text,
  reviewed_by uuid references auth.users (id) on delete restrict,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  constraint reports_details_length check (details is null or char_length(details) <= 4000),
  constraint reports_resolution_state check (
    (status = 'open' and resolution_reason is null and reviewed_by is null and reviewed_at is null)
    or (status in ('dismissed', 'action_taken') and reviewed_by is not null
      and reviewed_at is not null and char_length(btrim(coalesce(resolution_reason, ''))) > 0)
  )
);

create table app_private.audit_events (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references auth.users (id) on delete restrict,
  action text not null,
  target_type text not null,
  target_id text not null,
  occurred_at timestamptz not null default now(),
  reason text,
  constraint audit_events_action_length check (char_length(btrim(action)) between 1 and 80),
  constraint audit_events_target_type_length check (char_length(btrim(target_type)) between 1 and 80),
  constraint audit_events_reason_length check (reason is null or char_length(reason) <= 1000)
);

-- Foreign-key and common policy/query indexes.
create index lawyer_practice_areas_area_idx on public.lawyer_practice_areas (practice_area_id);
create index lawyer_public_profiles_listed_city_idx
  on public.lawyer_public_profiles (city, user_id)
  where is_listed;
create index lawyer_public_profiles_listed_available_idx
  on public.lawyer_public_profiles (available, city, user_id)
  where is_listed;
create index consultation_requests_citizen_created_idx
  on public.consultation_requests (citizen_id, created_at desc);
create index consultation_requests_lawyer_status_created_idx
  on public.consultation_requests (lawyer_id, status, created_at desc);
create index request_articles_article_idx on public.request_articles (article_no);
create index cases_lawyer_created_idx
  on app_private.cases (lawyer_id, created_at desc, id desc);
create index cases_request_lookup_idx
  on app_private.cases (accepted_request_id, lawyer_id, selected_citizen_id)
  where accepted_request_id is not null;
create index cases_lawyer_hearing_idx
  on app_private.cases (lawyer_id, hearing_at)
  where hearing_at is not null;
create index case_shares_citizen_shared_idx
  on public.case_shares (citizen_id, shared_at desc);
create index case_shares_lawyer_shared_idx
  on public.case_shares (lawyer_user_id, shared_at desc);
create index case_updates_case_posted_idx
  on public.case_updates (case_id, posted_at desc);
create index case_updates_lawyer_posted_idx on public.case_updates (lawyer_user_id, posted_at desc);
create index notifications_recipient_created_idx
  on public.notifications (recipient_id, created_at desc);
create index notifications_unread_idx
  on public.notifications (recipient_id, created_at desc)
  where read_at is null;
create index question_history_citizen_created_idx
  on public.question_history (citizen_id, created_at desc);
create index article_versions_published_idx
  on public.article_versions (article_no, version desc)
  where status = 'published';
create index helplines_verified_active_idx
  on public.helplines (jurisdiction, name_en)
  where active and verified_at is not null;
create index reports_lawyer_status_created_idx
  on public.reports (lawyer_id, status, created_at desc);
create index reports_reporter_created_idx
  on public.reports (reporter_id, created_at desc);
create index reports_reviewed_by_idx on public.reports (reviewed_by)
  where reviewed_by is not null;
create index reports_status_created_idx on public.reports (status, created_at desc);
create index audit_events_actor_occurred_idx
  on app_private.audit_events (actor_id, occurred_at desc);
create index audit_events_occurred_idx
  on app_private.audit_events (occurred_at desc, id desc);

comment on column public.practice_areas.id is
  'Bigint identity key for a seeded lookup catalog; all user and transaction IDs are UUID.';
comment on column app_private.cases.progress_percent is
  'Workflow stage progress only; never a prediction of case outcome.';
comment on column public.case_shares.progress_percent is
  'Workflow stage progress only; never a prediction of case outcome.';

revoke all on all functions in schema app_private from public, anon, authenticated;
revoke all on type app_private.account_role from public, anon, authenticated;
revoke all on type app_private.lawyer_application_status from public, anon, authenticated;
revoke all on type app_private.payment_status from public, anon, authenticated;

-- RLS is enabled at schema creation time. Policies and grants are in the next migration.
alter table public.profiles enable row level security;
alter table public.consent_acceptances enable row level security;
alter table app_private.account_roles enable row level security;
alter table app_private.user_contacts enable row level security;
alter table public.lawyer_public_profiles enable row level security;
alter table public.practice_areas enable row level security;
alter table public.lawyer_practice_areas enable row level security;
alter table public.lawyer_languages enable row level security;
alter table public.lawyer_courts enable row level security;
alter table app_private.lawyer_credentials enable row level security;
alter table public.consultation_requests enable row level security;
alter table public.request_articles enable row level security;
alter table app_private.cases enable row level security;
alter table app_private.case_private enable row level security;
alter table public.case_shares enable row level security;
alter table public.case_updates enable row level security;
alter table public.notifications enable row level security;
alter table public.question_history enable row level security;
alter table public.article_versions enable row level security;
alter table public.helplines enable row level security;
alter table public.reports enable row level security;
alter table app_private.audit_events enable row level security;

comment on table app_private.account_roles is
  'Authoritative app role state. Never accept role changes from auth user metadata or client table writes.';
comment on table app_private.user_contacts is
  'Private phone and emergency contact data. Only narrow owner/contact-consent RPCs may access it.';
comment on table app_private.lawyer_credentials is
  'Private submitted and verified license data. Evidence files are intentionally not stored.';
comment on table app_private.case_private is
  'Lawyer-only client name, private notes, reminders, and fee/payment values.';
comment on table app_private.audit_events is
  'Append-only administrative event metadata. Never store case text, credentials, or contact values.';
