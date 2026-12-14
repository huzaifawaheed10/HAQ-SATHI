begin;
create extension if not exists pgtap with schema extensions;
select no_plan();

-- All records below are synthetic and rolled back; never run these fixtures on hosted.
insert into auth.users (
  id,
  instance_id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  raw_app_meta_data,
  raw_user_meta_data,
  created_at,
  updated_at
) values
  ('00000000-0000-0000-0000-000000000101', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'citizen-one@haqsathi.test', '', now(), '{"provider":"email","providers":["email"]}', '{"role":"admin"}', now(), now()),
  ('00000000-0000-0000-0000-000000000102', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'citizen-two@haqsathi.test', '', now(), '{"provider":"email","providers":["email"]}', '{}', now(), now()),
  ('00000000-0000-0000-0000-000000000103', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'lawyer@haqsathi.test', '', now(), '{"provider":"email","providers":["email"]}', '{}', now(), now()),
  ('00000000-0000-0000-0000-000000000104', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'admin@haqsathi.test', '', now(), '{"provider":"email","providers":["email"]}', '{}', now(), now());

update app_private.account_roles
set role = 'admin', is_active = true
where user_id = '00000000-0000-0000-0000-000000000104';

-- Synthetic publication fixtures exist only inside this rolled-back test transaction.
insert into public.article_versions (
  article_no, version, title, official_text, summary_en, summary_ur,
  source_url, reviewer_name, reviewed_at, status, published_at
) values
  ('8A', 1, 'SYNTHETIC TEST ONLY', 'SYNTHETIC TEXT; NOT A LEGAL PROVISION.',
   'SYNTHETIC TEST ONLY', 'صرف مصنوعی ٹیسٹ', 'https://example.invalid/source',
   null, null, 'draft', null),
  ('8B', 1, 'SYNTHETIC TEST ONLY', 'SYNTHETIC TEXT; NOT A LEGAL PROVISION.',
   'SYNTHETIC TEST ONLY', 'صرف مصنوعی ٹیسٹ', 'https://example.invalid/source',
   'Synthetic Test Reviewer', now(), 'published', now());
insert into public.helplines (
  name_en, name_ur, phone, jurisdiction, source_url, verified_at, active
) values
  ('SYNTHETIC TEST ONLY', 'صرف مصنوعی ٹیسٹ', '+000000000', 'Test only',
   'https://example.invalid/helpline', now(), true),
  ('SYNTHETIC UNVERIFIED TEST', 'غیر مصدقہ مصنوعی ٹیسٹ', '+000000001', 'Test only',
   'https://example.invalid/unverified', null, true);

select is(
  (select count(*)::integer from pg_class as relation
   join pg_namespace as schema on schema.oid = relation.relnamespace
   where schema.nspname in ('public', 'app_private')
     and relation.relkind = 'r'
     and relation.relname = any(array[
       'profiles', 'consent_acceptances', 'lawyer_public_profiles', 'practice_areas',
       'lawyer_practice_areas', 'lawyer_languages', 'lawyer_courts',
       'consultation_requests', 'request_articles', 'case_shares', 'case_updates',
       'notifications', 'question_history', 'article_versions', 'helplines', 'reports',
       'account_roles', 'user_contacts', 'lawyer_credentials', 'cases', 'case_private',
       'audit_events'
     ])
     and not relation.relrowsecurity),
  0,
  'RLS is enabled on every project table in public and app_private'
);
select ok(not has_table_privilege('anon', 'public.profiles', 'select'),
  'anonymous users cannot read private profiles');
select ok(not has_table_privilege('authenticated', 'app_private.account_roles', 'update'),
  'authenticated users cannot update authoritative roles');
select ok(not has_table_privilege('authenticated', 'app_private.case_private', 'select'),
  'case private table has no direct client grant');
select ok(not exists (
  select 1 from information_schema.columns
  where table_schema = 'public'
    and table_name = 'case_shares'
    and column_name in ('private_notes', 'fee_amount_paisa', 'client_name')
), 'client share projection contains no private case columns');

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';

select is((select account_role_text from public.get_my_account_status()), 'citizen',
  'signup metadata cannot grant the administrator role');
select is((select count(*)::integer from public.profiles), 1,
  'citizen sees only their own profile');
select is((select count(*)::integer from public.profiles
  where user_id = '00000000-0000-0000-0000-000000000102'), 0,
  'citizen cannot read another citizen profile');
select lives_ok(
  $$insert into public.question_history (citizen_id, question, matched_article_nos)
    values ('00000000-0000-0000-0000-000000000101', 'Synthetic test question', array['8', '9A'])$$,
  'citizen can save validated private question history'
);
select throws_ok(
  $$insert into public.question_history (citizen_id, question, matched_article_nos)
    values ('00000000-0000-0000-0000-000000000101', 'Synthetic test question', array['999'])$$,
  '23514',
  'question history rejects article identifiers outside the approved format'
);
select throws_ok(
  $$insert into public.question_history (citizen_id, question, matched_article_nos)
    values ('00000000-0000-0000-0000-000000000101', 'Synthetic test question', array[null]::text[])$$,
  '23514',
  'question history rejects null article identifiers'
);
select lives_ok(
  $$select public.record_consent_acceptance('SYNTHETIC-CONSENT-V1')$$,
  'citizen can record an explicit versioned consent receipt'
);
select is((select count(*)::integer from public.consent_acceptances), 1,
  'consent receipt is visible only to its owner');
select throws_ok(
  $$select * from app_private.account_roles$$,
  '42501',
  'clients cannot query the private role table'
);
-- Applicant flow: pending status is not a lawyer role and is not in the public directory.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select lives_ok(
  $$select public.submit_lawyer_application('SYNTHETIC-LICENSE-103', 'SYNTHETIC BAR')$$,
  'citizen may submit a lawyer application'
);
select is((select account_role_text from public.get_my_account_status()), 'citizen',
  'pending applicant retains only the citizen role');
select is((select status from public.get_my_lawyer_application()), 'pending',
  'applicant can read their own pending status');
select lives_ok(
  $$update public.lawyer_public_profiles
    set display_name = 'Synthetic Lawyer', city = 'Test City', available = true
    where user_id = '00000000-0000-0000-0000-000000000103'$$,
  'pending applicant can edit their non-sensitive draft profile'
);
select throws_ok(
  $$select public.set_my_lawyer_office_pin(null, null, true)$$,
  '22023',
  'sharing an office pin requires valid explicit coordinates'
);
select lives_ok(
  $$select public.set_my_lawyer_office_pin(1, 2, true)$$,
  'lawyer can opt in to a public office pin through the consent RPC'
);
select is((select count(*)::integer from public.lawyer_public_profiles
  where user_id = '00000000-0000-0000-0000-000000000103'
    and office_pin_shared_at is not null), 1,
  'office pin includes a server-recorded consent timestamp');
select lives_ok(
  $$select public.set_my_lawyer_office_pin(null, null, false)$$,
  'lawyer can withdraw office pin sharing'
);
select is((select count(*)::integer from public.lawyer_public_profiles
  where user_id = '00000000-0000-0000-0000-000000000103' and is_listed), 0,
  'pending lawyer profile is not publicly listed');
select throws_ok(
  $$update public.lawyer_public_profiles set is_listed = true
    where user_id = '00000000-0000-0000-0000-000000000103'$$,
  '42501',
  'lawyer cannot grant their own public listing'
);

-- Admin review uses an isolated synthetic administrator and only grants lawyer after approval.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000104';
select throws_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000104', 'approve', null)$$,
  '42501',
  'administrator cannot self-approve without an application'
);
select lives_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000103', 'approve', null)$$,
  'administrator approval records verification through the guarded function'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select is((select status from public.get_my_lawyer_application()), 'verified',
  'approved applicant can see verified status');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000104';
select is((select account_role_text from public.get_my_account_status()), 'admin',
  'reviewing administrator role remains unchanged');
select is((select count(*)::integer from public.admin_get_lawyer_applications('verified')
  where lawyer_user_id = '00000000-0000-0000-0000-000000000103'), 1,
  'administrator can read a scoped verification queue through an RPC');

-- Public directory includes approved safe fields but never credentials or contacts.
set local role anon;
set local request.jwt.claim.sub = '';
select throws_ok(
  $$select * from public.get_my_contacts()$$,
  '42501',
  'anonymous users cannot call private contact RPCs'
);
select is((select count(*)::integer from public.lawyer_public_profiles
  where user_id = '00000000-0000-0000-0000-000000000103'), 1,
  'anonymous visitor can see the approved lawyer public profile');
select is((select count(*)::integer from public.article_versions where article_no = '8B'), 1,
  'anonymous visitor sees published reviewed content');
select is((select count(*)::integer from public.article_versions where article_no = '8A'), 0,
  'anonymous visitor cannot see a draft article');
select is((select count(*)::integer from public.helplines
  where name_en = 'SYNTHETIC TEST ONLY'), 1,
  'anonymous visitor sees active verified helplines');
select is((select count(*)::integer from public.helplines
  where name_en = 'SYNTHETIC UNVERIFIED TEST'), 0,
  'anonymous visitor cannot see an unverified helpline');
select ok(not has_table_privilege('anon', 'app_private.lawyer_credentials', 'select'),
  'anonymous visitor has no credential-table grant');

-- Request idempotency, participant isolation, consent-gated contacts, and case sharing.
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select lives_ok(
  $$select public.set_my_contacts('+000000101', '+000000199')$$,
  'citizen can save private contacts through the owner-only RPC'
);
select is((select phone from public.get_my_contacts()), '+000000101',
  'citizen can read their own private phone through the RPC');
select throws_ok(
  $$insert into public.consultation_requests (
    citizen_id, lawyer_id, purpose, description, idempotency_key
  ) values (
    '00000000-0000-0000-0000-000000000101',
    '00000000-0000-0000-0000-000000000103',
    'consultation', 'direct insert must be denied',
    '00000000-0000-0000-0000-000000000202'
  )$$,
  '42501',
  'clients cannot bypass the request submission RPC'
);
do $$
begin
  perform set_config('haqsathi_test.request_id', public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000103',
    'consultation',
    'Synthetic request description for isolated testing.',
    true,
    '00000000-0000-0000-0000-000000000201',
    array['8', '10']
  )::text, true);
end;
$$;
select is(public.submit_consultation_request(
  '00000000-0000-0000-0000-000000000103',
  'consultation',
  'Synthetic request description for isolated testing.',
  true,
  '00000000-0000-0000-0000-000000000201',
  array['10', '8', '8']
)::text, current_setting('haqsathi_test.request_id'),
  'same idempotency key and payload return the original request');
select throws_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000103', 'consultation',
    'Different payload', true, '00000000-0000-0000-0000-000000000201', array['8', '10'])$$,
  '22023',
  'idempotency key cannot be reused for a different payload'
);
select is((select count(*)::integer from public.get_accepted_contact(
  current_setting('haqsathi_test.request_id')::uuid)), 0,
  'contact details remain hidden before acceptance');
select is((select count(*)::integer from public.consultation_requests), 1,
  'citizen can see their request');
select lives_ok(
  $$insert into public.reports (reporter_id, lawyer_id, reason, details)
    values ('00000000-0000-0000-0000-000000000101',
      '00000000-0000-0000-0000-000000000103', 'synthetic test reason', 'Synthetic details.')$$,
  'citizen can submit a report about a listed lawyer'
);
select is((select count(*)::integer from public.reports), 1,
  'reporter can read their own report');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000102';
select is((select count(*)::integer from public.consultation_requests), 0,
  'unrelated citizen cannot see the consultation request');
select is((select count(*)::integer from public.reports), 0,
  'unrelated citizen cannot read another citizen report');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000104';
select is((select count(*)::integer from public.reports), 1,
  'administrator can review report rows');
select throws_ok(
  $$select * from app_private.user_contacts$$,
  '42501',
  'administrator cannot directly query citizen contact records'
);
select throws_ok(
  $$select * from app_private.case_private$$,
  '42501',
  'administrator cannot directly query private case notes or fees'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select lives_ok(
  $$select public.set_my_contacts('+000000103', null)$$,
  'lawyer can save their own private contact through the RPC'
);
select throws_ok(
  $$select public.create_case(
    current_setting('haqsathi_test.request_id')::uuid,
    'Synthetic private case title', 'Synthetic client name', 'Synthetic court',
    'Synthetic case type', now() + interval '7 days', 60,
    'Synthetic private notes must never be returned to the client.', 125000, 'unpaid')$$,
  '42501',
  'lawyer cannot create a case from a request that is not accepted'
);
select is((select count(*)::integer from public.case_shares), 0,
  'unaccepted request cannot be used to create a shared case');

select lives_ok(
  $$select public.decide_consultation_request(
    current_setting('haqsathi_test.request_id')::uuid, 'accepted')$$,
  'assigned lawyer can accept the request exactly once'
);
select throws_ok(
  $$select public.decide_consultation_request(
    current_setting('haqsathi_test.request_id')::uuid, 'accepted')$$,
  '55000',
  'a consultation decision cannot be replayed'
);
select is((select count(*)::integer from public.get_accepted_contact(
  current_setting('haqsathi_test.request_id')::uuid)), 1,
  'accepted request with consent reveals only the counterpart phone');
do $$
begin
  perform set_config('haqsathi_test.case_id', public.create_case(
    current_setting('haqsathi_test.request_id')::uuid,
    'Synthetic private case title',
    'Synthetic client name',
    'Synthetic court',
    'Synthetic case type',
    now() + interval '7 days',
    60,
    'Synthetic private notes must never be returned to the client.',
    125000,
    'unpaid'
  )::text, true);
end;
$$;
select is((select count(*)::integer from public.case_shares), 1,
  'a case linked to an accepted request creates one client projection');
select throws_ok(
  $$select public.advance_case_stage(
    current_setting('haqsathi_test.case_id')::uuid, 'evidence')$$,
  '22023',
  'case stage cannot skip an ordered stage'
);
select is(public.advance_case_stage(
  current_setting('haqsathi_test.case_id')::uuid, 'hearing')::text,
  'hearing',
  'lawyer can advance the case exactly one stage');
select lives_ok(
  $$select public.post_case_update(
    current_setting('haqsathi_test.case_id')::uuid,
    'Synthetic private-only update.', false)$$,
  'lawyer can add a private update to their open case'
);
select lives_ok(
  $$select public.post_case_update(
    current_setting('haqsathi_test.case_id')::uuid,
    'Synthetic client-visible update.', true)$$,
  'lawyer can add a separately visible client update'
);
select lives_ok(
  $$select public.mark_case_paid(current_setting('haqsathi_test.case_id')::uuid)$$,
  'lawyer can record an unpaid fee as paid'
);
select is((select payment_status from public.get_my_cases()
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 'paid',
  'lawyer records paid status without processing a payment');
select throws_ok(
  $$select public.mark_case_paid(current_setting('haqsathi_test.case_id')::uuid)$$,
  '55000',
  'paid status cannot be replayed'
);
select is(public.advance_case_stage(
  current_setting('haqsathi_test.case_id')::uuid, 'evidence')::text,
  'evidence', 'case advances from hearing to evidence');
select is(public.advance_case_stage(
  current_setting('haqsathi_test.case_id')::uuid, 'arguments')::text,
  'arguments', 'case advances from evidence to arguments');
select is(public.advance_case_stage(
  current_setting('haqsathi_test.case_id')::uuid, 'judgment')::text,
  'judgment', 'case advances from arguments to judgment');
select is(public.advance_case_stage(
  current_setting('haqsathi_test.case_id')::uuid, 'closed')::text,
  'closed', 'case closes after judgment');
select throws_ok(
  $$select public.post_case_update(
    current_setting('haqsathi_test.case_id')::uuid, 'No updates after closing.', true)$$,
  '42501',
  'closed case cannot accept new updates'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select is((select count(*)::integer from public.case_shares), 1,
  'selected citizen can read their case projection');
select is((select stage::text from public.case_shares
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 'closed',
  'case projection reflects the final guarded stage transition');
select is((select count(*)::integer from public.case_updates
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 1,
  'client can read only explicitly visible updates');
select is((select count(*)::integer from public.get_accepted_contact(
  current_setting('haqsathi_test.request_id')::uuid)), 1,
  'accepted citizen sees the lawyer phone but never emergency phone');
select throws_ok(
  $$select * from app_private.case_private$$,
  '42501',
  'citizen cannot query private case notes or fees'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000102';
select is((select count(*)::integer from public.case_shares), 0,
  'unselected citizen cannot read another client case projection');
select is((select count(*)::integer from public.case_updates), 0,
  'unselected citizen cannot read case updates');

select * from finish();
rollback;
