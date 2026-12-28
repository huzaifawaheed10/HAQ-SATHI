-- Needs a database without any data, with admin_overview_counts.sql applied.
-- Never run it on a hosted project. All rows are synthetic and rolled back at
-- the end.
begin;
create extension if not exists pgtap with schema extensions;
select plan(10);

-- 301-302 citizens. 303-305 verified lawyers, 306 verified but deactivated,
-- 307 waiting for review. 308 administrator, 309 deactivated administrator,
-- 310 administrator who has not accepted the current consent.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated',
  'overview-' || n || '@haqsathi.test', '', now(),
  '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
from generate_series(301, 310) as n;

-- The terms of use are accepted, so that sharing, requests and reports work.
insert into public.terms_acceptances (user_id, terms_version)
select id, app_private.current_terms_version() from auth.users;

update app_private.account_roles
set role = 'admin'
where user_id in (
  '00000000-0000-0000-0000-000000000308',
  '00000000-0000-0000-0000-000000000309',
  '00000000-0000-0000-0000-000000000310'
);
update app_private.account_roles
set is_active = false
where user_id = '00000000-0000-0000-0000-000000000309';
insert into public.consent_acceptances (user_id, consent_version)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  app_private.current_consent_version()
from generate_series(301, 309) as n;

select ok(not has_function_privilege(
  'anon', 'public.admin_get_overview_counts()', 'execute'),
  'guests cannot call the function');
select ok(has_function_privilege(
  'authenticated', 'public.admin_get_overview_counts()', 'execute'),
  'signed-in users can call it; the function itself checks who they are');
select is(
  (select prosecdef and proconfig = array['search_path=""']
   from pg_proc where oid = 'public.admin_get_overview_counts()'::regprocedure),
  true,
  'it runs as its owner with an empty search path'
);

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000308';
select is(
  (select to_jsonb(counts) from public.admin_get_overview_counts() as counts),
  '{
    "open_reports": 0,
    "verified_lawyers": 0,
    "verified_lawyers_by_city": [],
    "questions_asked": 0,
    "questions_this_week": 0,
    "requests_by_status": {"sent": 0, "accepted": 0, "declined": 0, "cancelled": 0}
  }'::jsonb,
  'without any data every figure is zero'
);
reset role;

update app_private.account_roles
set role = 'lawyer'
where user_id in (
  '00000000-0000-0000-0000-000000000303',
  '00000000-0000-0000-0000-000000000304',
  '00000000-0000-0000-0000-000000000305',
  '00000000-0000-0000-0000-000000000306',
  '00000000-0000-0000-0000-000000000307'
);
update app_private.account_roles
set is_active = false
where user_id = '00000000-0000-0000-0000-000000000306';
insert into public.lawyer_public_profiles (user_id, city) values
  ('00000000-0000-0000-0000-000000000303', 'Peshawar'),
  ('00000000-0000-0000-0000-000000000304', ' peshawar '),
  ('00000000-0000-0000-0000-000000000305', null),
  ('00000000-0000-0000-0000-000000000306', 'Lahore'),
  ('00000000-0000-0000-0000-000000000307', 'Lahore');
insert into app_private.lawyer_credentials (
  lawyer_user_id, submitted_license, bar_council, verified_license, status,
  reviewed_by, reviewed_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  'SYNTHETIC-' || n, 'Synthetic Bar Council', 'SYNTHETIC-' || n,
  'verified'::app_private.lawyer_application_status,
  '00000000-0000-0000-0000-000000000308'::uuid, now()
from generate_series(303, 306) as n;
insert into app_private.lawyer_credentials (
  lawyer_user_id, submitted_license, bar_council
) values (
  '00000000-0000-0000-0000-000000000307', 'SYNTHETIC-307', 'Synthetic Bar Council'
);

insert into public.reports (reporter_id, lawyer_id, reason) values
  ('00000000-0000-0000-0000-000000000301',
   '00000000-0000-0000-0000-000000000303', 'synthetic reason'),
  ('00000000-0000-0000-0000-000000000302',
   '00000000-0000-0000-0000-000000000304', 'synthetic reason');
insert into public.reports (
  reporter_id, lawyer_id, reason, status, resolution_reason, reviewed_by, reviewed_at
) values (
  '00000000-0000-0000-0000-000000000301',
  '00000000-0000-0000-0000-000000000305', 'synthetic reason', 'dismissed',
  'synthetic resolution', '00000000-0000-0000-0000-000000000308', now()
);

-- Written by the database itself: nobody is signed in.
set local request.jwt.claim.sub = '';
insert into public.consultation_requests (
  citizen_id, lawyer_id, purpose, description, status, idempotency_key, decided_at
) values
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-000000000303',
   'consultation', 'Synthetic request', 'sent', gen_random_uuid(), null),
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-000000000304',
   'consultation', 'Synthetic request', 'accepted', gen_random_uuid(), now()),
  ('00000000-0000-0000-0000-000000000302', '00000000-0000-0000-0000-000000000303',
   'consultation', 'Synthetic request', 'accepted', gen_random_uuid(), now()),
  ('00000000-0000-0000-0000-000000000302', '00000000-0000-0000-0000-000000000304',
   'consultation', 'Synthetic request', 'cancelled', gen_random_uuid(), now());

-- One question at the first moment of this week in Pakistan, one a second
-- earlier, and one now.
insert into public.question_history (citizen_id, question, created_at)
select '00000000-0000-0000-0000-000000000301'::uuid, 'Synthetic question', asked.at
from (values
  (now()),
  (date_trunc('week', now() at time zone 'Asia/Karachi') at time zone 'Asia/Karachi'),
  (date_trunc('week', now() at time zone 'Asia/Karachi') at time zone 'Asia/Karachi'
    - interval '1 second')
) as asked (at);

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000308';
select is(
  (select to_jsonb(counts) from public.admin_get_overview_counts() as counts),
  '{
    "open_reports": 2,
    "verified_lawyers": 3,
    "verified_lawyers_by_city": [
      {"city": "Peshawar", "lawyers": 2},
      {"city": null, "lawyers": 1}
    ],
    "questions_asked": 3,
    "questions_this_week": 2,
    "requests_by_status": {"sent": 1, "accepted": 2, "declined": 0, "cancelled": 1}
  }'::jsonb,
  'an administrator gets these six counts and nothing else'
);

-- For pgTAP 1.3.3 the third argument is the expected message; NULL checks the
-- SQLSTATE only.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000301';
select throws_ok(
  $$select * from public.admin_get_overview_counts()$$, '42501', null,
  'a citizen is refused');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000303';
select throws_ok(
  $$select * from public.admin_get_overview_counts()$$, '42501', null,
  'a verified lawyer is refused');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000309';
select throws_ok(
  $$select * from public.admin_get_overview_counts()$$, '42501', null,
  'a deactivated administrator is refused');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000310';
select throws_ok(
  $$select * from public.admin_get_overview_counts()$$, '42501', null,
  'an administrator without the current consent is refused');
set local request.jwt.claim.sub = '';
select throws_ok(
  $$select * from public.admin_get_overview_counts()$$, '42501', null,
  'a call without a signed-in user is refused');

select * from finish();
rollback;
