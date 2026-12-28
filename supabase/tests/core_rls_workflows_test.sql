begin;
create extension if not exists pgtap with schema extensions;
select plan(214);

-- Synthetic fixtures only. The transaction is rolled back at the end.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
  ('00000000-0000-0000-0000-000000000101', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'citizen-one@haqsathi.test', '', now(), '{"provider":"email","providers":["email"]}', '{"role":"admin"}', now(), now()),
  ('00000000-0000-0000-0000-000000000102', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'citizen-two@haqsathi.test', '', now(), '{"provider":"email","providers":["email"]}', '{}', now(), now()),
  ('00000000-0000-0000-0000-000000000103', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'lawyer@haqsathi.test', '', now(), '{"provider":"email","providers":["email"]}', '{}', now(), now()),
  ('00000000-0000-0000-0000-000000000104', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'admin@haqsathi.test', '', now(), '{"provider":"email","providers":["email"]}', '{}', now(), now());

-- The terms of use are accepted, so that sharing, requests and reports work.
insert into public.terms_acceptances (user_id, terms_version)
select id, app_private.current_terms_version() from auth.users;

-- A request needs a name.
update public.profiles set display_name = 'Synthetic Citizen'
where user_id in (
  '00000000-0000-0000-0000-000000000101',
  '00000000-0000-0000-0000-000000000102'
);

-- Simulate a pre-existing Auth identity without HaqSathi projections. The
-- migration backfill and insert trigger both call the same idempotent helper.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values (
  '00000000-0000-0000-0000-000000000105',
  '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
  'legacy-lawyer@haqsathi.test', '', now(),
  '{"provider":"email","providers":["email"]}', '{"role":"admin"}', now(), now()
);
insert into public.terms_acceptances (user_id, terms_version)
values ('00000000-0000-0000-0000-000000000105', app_private.current_terms_version());
delete from app_private.user_contacts
where user_id = '00000000-0000-0000-0000-000000000105';
delete from app_private.account_roles
where user_id = '00000000-0000-0000-0000-000000000105';
delete from public.profiles
where user_id = '00000000-0000-0000-0000-000000000105';
select lives_ok(
  $$select app_private.ensure_auth_user_rows('00000000-0000-0000-0000-000000000105')$$,
  'backfill provisions an Auth user created before the HaqSathi trigger'
);
select is((select role::text from app_private.account_roles
  where user_id = '00000000-0000-0000-0000-000000000105'), 'citizen',
  'backfill ignores pre-existing Auth metadata when assigning a role');
select lives_ok(
  $$select app_private.ensure_auth_user_rows('00000000-0000-0000-0000-000000000105')$$,
  'Auth backfill can be safely repeated');

-- Admin provisioning is an operator action, never derived from Auth metadata.
update app_private.account_roles
set role = 'admin'
where user_id = '00000000-0000-0000-0000-000000000104';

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
     and relation.relkind in ('r', 'p')),
  29,
  'the expected 29 public and private application tables exist'
);
select is(
  (select count(*)::integer from pg_class as relation
   join pg_namespace as schema on schema.oid = relation.relnamespace
   where schema.nspname in ('public', 'app_private')
     and relation.relkind in ('r', 'p')
     and relation.relrowsecurity),
  29,
  'RLS is enabled on all 29 public and private application tables'
);
select is(
  (select count(*)::integer
   from pg_constraint as fk
   join pg_class as relation on relation.oid = fk.conrelid
   join pg_namespace as schema on schema.oid = relation.relnamespace
   where schema.nspname in ('public', 'app_private')
     and fk.contype = 'f'
     and fk.confdeltype = 'a'),
  0,
  'every application foreign key specifies its delete behavior'
);
select ok(not has_table_privilege('anon', 'public.profiles', 'select'),
  'anonymous users cannot read private profiles');
select ok(not has_table_privilege('authenticated', 'app_private.account_roles', 'update'),
  'authenticated users cannot update authoritative roles');
select ok(not has_table_privilege('authenticated', 'app_private.account_roles', 'insert'),
  'authenticated users cannot insert or elevate account roles');
select ok(not has_table_privilege('authenticated', 'app_private.case_private', 'select'),
  'case private table has no direct client grant');
select ok(not has_table_privilege('authenticated', 'public.consent_acceptances', 'insert'),
  'consent receipts can only be recorded through the version-checking RPC');
select ok(not has_function_privilege(
  'authenticated', 'app_private.is_active_contact_account(uuid)', 'execute'),
  'clients cannot probe another account through the internal contact-status helper');
select ok(not has_function_privilege(
  'authenticated', 'app_private.ensure_auth_user_rows(uuid)', 'execute'),
  'clients cannot invoke internal Auth provisioning');
select ok(not has_function_privilege(
  'authenticated', 'app_private.lock_verified_active_lawyer(uuid)', 'execute'),
  'clients cannot acquire locks on arbitrary lawyer accounts');
select ok(has_function_privilege(
  'authenticated', 'app_private.has_active_contact_account()', 'execute'),
  'RLS exposes only a self-scoped active-contact predicate');
select ok(not exists (
  select 1 from information_schema.columns
  where table_schema = 'public'
    and table_name = 'case_shares'
    and column_name in ('private_notes', 'fee_amount_paisa', 'client_name', 'reminder_minutes')
), 'client projection contains no private case columns');
select is(
  (select count(*)::integer from auth.users as auth_user
   left join public.profiles as profile on profile.user_id = auth_user.id
   left join app_private.account_roles as account_role on account_role.user_id = auth_user.id
   left join app_private.user_contacts as contacts on contacts.user_id = auth_user.id
   where profile.user_id is null or account_role.user_id is null or contacts.user_id is null),
  0,
  'new and backfilled Auth users receive profile, citizen role, and contact rows'
);

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';

select is((select account_role_text from public.get_my_account_status()), 'citizen',
  'signup metadata cannot grant the administrator role');
select is((select required_consent_version from public.get_my_account_status()), 'privacy-safety-v1',
  'account bootstrap exposes the current consent version for routing');
select is((select has_current_consent from public.get_my_account_status()), false,
  'new account has not accepted the current consent');
select is((select app_private.has_active_contact_account()), true,
  'the self-scoped contact predicate recognizes an active citizen');
-- For pgTAP 1.3.3, the third argument following a SQLSTATE is the expected
-- error message. NULL checks SQLSTATE while the fourth argument describes the test.
select throws_ok(
  $$select app_private.is_active_contact_account('00000000-0000-0000-0000-000000000102')$$,
  '42501',
  null,
  'client cannot query another account active-contact status'
);
select is((select count(*)::integer from public.profiles), 1,
  'citizen sees only their own profile');
select is((select count(*)::integer from public.profiles
  where user_id = '00000000-0000-0000-0000-000000000102'), 0,
  'citizen cannot read another citizen profile');
select throws_ok(
  $$insert into public.consent_acceptances (user_id, consent_version)
    values ('00000000-0000-0000-0000-000000000101', 'arbitrary-version')$$,
  '42501',
  null,
  'client cannot bypass the exact-version consent RPC'
);
select throws_ok(
  $$select public.record_consent_acceptance('OLD-CONSENT-V0')$$,
  '22023',
  null,
  'only the current consent version can be accepted'
);
select throws_ok(
  $$select public.set_my_contacts('+000000101', null)$$,
  '42501',
  null,
  'private contact writes require current consent'
);
select throws_ok(
  $$select public.submit_lawyer_application(
    'Synthetic Citizen', 'SYNTHETIC-LICENSE-101', 'SYNTHETIC BAR')$$,
  '42501',
  null,
  'restricted lawyer application requires current consent'
);
select throws_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000103', 'consultation', 'Synthetic request',
    false, '00000000-0000-0000-0000-000000000201', array[]::text[])$$,
  '42501',
  null,
  'consultation requests require current consent'
);
select lives_ok(
  $$select public.record_consent_acceptance('privacy-safety-v1')$$,
  'citizen can accept the current consent version'
);
select is((select has_current_consent from public.get_my_account_status()), true,
  'current consent status is reflected immediately');
select is((select count(*)::integer from public.consent_acceptances), 1,
  'consent receipt is visible only to its owner');
select lives_ok(
  $$insert into public.question_history (citizen_id, question, matched_article_nos)
    values ('00000000-0000-0000-0000-000000000101', 'Synthetic test question', array['8', '9A'])$$,
  'citizen can save validated private question history'
);
select throws_ok(
  $$insert into public.question_history (citizen_id, question, matched_article_nos)
    values ('00000000-0000-0000-0000-000000000101', 'Synthetic test question', array['999'])$$,
  '23514',
  null,
  'question history rejects article identifiers outside the allowed range'
);
select throws_ok(
  $$insert into public.question_history (citizen_id, question, matched_article_nos)
    values ('00000000-0000-0000-0000-000000000101', 'Synthetic test question', array[null]::text[])$$,
  '23514',
  null,
  'question history rejects null article identifiers'
);
select throws_ok(
  $$select * from app_private.account_roles$$,
  '42501',
  null,
  'clients cannot query the private role table'
);

-- A pending/rejected applicant remains a citizen until approval.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select throws_ok(
  $$select public.submit_lawyer_application(
    'Synthetic Lawyer One', 'SYNTHETIC-LICENSE-103', 'SYNTHETIC BAR')$$,
  '42501',
  null,
  'lawyer application requires current consent'
);
select lives_ok(
  $$select public.record_consent_acceptance('privacy-safety-v1')$$,
  'applicant can accept current consent'
);
update public.profiles
set display_name = 'Synthetic Lawyer One', city = 'Synthetic City'
where user_id = '00000000-0000-0000-0000-000000000103';
select lives_ok(
  $$select public.submit_lawyer_application(
    'Synthetic Lawyer One', 'SYNTHETIC-LICENSE-103', 'SYNTHETIC BAR')$$,
  'citizen may submit a lawyer application'
);
select is((select account_role_text from public.get_my_account_status()), 'citizen',
  'pending applicant retains only the citizen role');
select is((select status from public.get_my_lawyer_application()), 'pending',
  'applicant can read their own pending status');
select lives_ok(
  $$update public.lawyer_public_profiles
    set city = 'Draft City', available = true
    where user_id = '00000000-0000-0000-0000-000000000103'$$,
  'pending applicant can edit allowed draft profile fields'
);
select throws_ok(
  $$update public.lawyer_public_profiles set display_name = 'Forged Name'
    where user_id = '00000000-0000-0000-0000-000000000103'$$,
  '42501',
  null,
  'lawyer display name cannot bypass the canonical profile field'
);
select throws_ok(
  $$select public.set_my_lawyer_office_pin(null, null, true)$$,
  '22023',
  null,
  'sharing an office pin requires valid explicit coordinates'
);
select lives_ok(
  $$select public.set_my_lawyer_office_pin(1, 2, true)$$,
  'eligible applicant can opt in to an office pin through the consent RPC'
);
select is((select count(*)::integer from public.lawyer_public_profiles
  where user_id = '00000000-0000-0000-0000-000000000103'
    and office_pin_shared_at is not null), 1,
  'shared lawyer pin includes a server timestamp');
select lives_ok(
  $$select public.set_my_lawyer_office_pin(null, null, false)$$,
  'lawyer can withdraw office pin sharing'
);
select is((select count(*)::integer from public.lawyer_public_profiles
  where user_id = '00000000-0000-0000-0000-000000000103' and is_listed), 0,
  'pending lawyer is not publicly listed');
select throws_ok(
  $$update public.lawyer_public_profiles set is_listed = true
    where user_id = '00000000-0000-0000-0000-000000000103'$$,
  '42501',
  null,
  'lawyer cannot grant their own public listing'
);

-- Admin review/rejection, rejected profile edits, credential correction, and resubmission.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000104';
select lives_ok(
  $$select public.record_consent_acceptance('privacy-safety-v1')$$,
  'provisioned administrator can accept current consent'
);
select throws_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000104', 'approve', null, 'SYNTHETIC-LICENSE-104')$$,
  '42501',
  null,
  'administrator cannot approve their own account'
);
select lives_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000103', 'reject', 'Synthetic correction required', null)$$,
  'admin can reject with a reason'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select is((select status from public.get_my_lawyer_application()), 'rejected',
  'applicant sees rejected status');
select is((select rejection_reason from public.get_my_lawyer_application()),
  'Synthetic correction required', 'applicant sees the rejection reason');
select lives_ok(
  $$update public.lawyer_public_profiles
    set city = 'Corrected City', bio = 'Synthetic corrected profile'
    where user_id = '00000000-0000-0000-0000-000000000103'$$,
  'rejected applicant can correct profile before resubmission'
);
update public.profiles
set display_name = 'Synthetic Lawyer Corrected'
where user_id = '00000000-0000-0000-0000-000000000103';
select is((select display_name from public.lawyer_public_profiles
  where user_id = '00000000-0000-0000-0000-000000000103'),
  'Synthetic Lawyer Corrected', 'canonical profile name synchronizes to public lawyer profile');
select lives_ok(
  $$select public.submit_lawyer_application('Synthetic Lawyer Corrected',
    'SYNTHETIC-LICENSE-103-CORRECTED', 'SYNTHETIC BAR')$$,
  'rejected applicant can correct credentials and resubmit'
);
select is((select status from public.get_my_lawyer_application()), 'pending',
  'resubmission returns application to pending');
select is((select rejection_reason from public.get_my_lawyer_application()), null::text,
  'resubmission clears the old rejection reason');

reset role;
select throws_ok(
  $$update app_private.lawyer_credentials
    set status = 'verified', verified_license = 'MISMATCHED-LICENSE',
      reviewed_by = '00000000-0000-0000-0000-000000000104', reviewed_at = now()
    where lawyer_user_id = '00000000-0000-0000-0000-000000000103'$$,
  '23514',
  null,
  'database constraint rejects verified credentials that differ from the submission'
);
set local role authenticated;

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000104';
select throws_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000103', 'approve', null, 'DIFFERENT-LICENSE')$$,
  '22023',
  null,
  'admin cannot verify a credential that differs from the submitted license'
);
select lives_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000103', 'approve', null,
    'synthetic-license-103-corrected')$$,
  'admin can approve the matching submitted credential'
);
select is((select verified_license from public.admin_get_lawyer_applications('verified')
  where lawyer_user_id = '00000000-0000-0000-0000-000000000103'),
  'synthetic-license-103-corrected', 'verified license is independently recorded by admin review');
select is((select account_role_text from public.get_my_account_status()), 'admin',
  'admin role remains unchanged after review');

-- A second independently verified lawyer supports cross-account isolation checks.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000105';
select is((select account_role_text from public.get_my_account_status()), 'citizen',
  'pre-existing Auth identity remains a citizen until the normal review flow approves it');
select lives_ok(
  $$select public.record_consent_acceptance('privacy-safety-v1')$$,
  'second lawyer applicant accepts current consent'
);
update public.profiles
set display_name = 'Synthetic Lawyer Two', city = 'Synthetic City'
where user_id = '00000000-0000-0000-0000-000000000105';
select lives_ok(
  $$select public.submit_lawyer_application(
    'Synthetic Lawyer Two', 'SYNTHETIC-LICENSE-105', 'SYNTHETIC BAR')$$,
  'second independent lawyer can submit credentials'
);
-- Availability defaults to false and must be enabled by the applicant; admin
-- approval lists the lawyer but does not opt them into accepting requests.
do $$
begin
  update public.lawyer_public_profiles
  set available = true
  where user_id = '00000000-0000-0000-0000-000000000105';
  if not found then
    raise exception 'Second lawyer fixture could not set its availability';
  end if;
end;
$$;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000104';
select lives_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000105', 'approve', null, 'SYNTHETIC-LICENSE-105')$$,
  'administrator approves the independent second lawyer account'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000102';
select is((select count(*)::integer from public.lawyer_public_profiles
  where user_id = '00000000-0000-0000-0000-000000000103'), 1,
  'listed verified active lawyer is visible in the directory');
set local role anon;
set local request.jwt.claim.sub = '';
select throws_ok(
  $$select count(*) from public.lawyer_public_profiles$$,
  '42501', null, 'the directory is closed to anonymous visitors');
select is((select count(*)::integer from public.article_versions where article_no = '8B'), 1,
  'anonymous visitor sees published reviewed content');
select is((select count(*)::integer from public.article_versions where article_no = '8A'), 0,
  'anonymous visitor cannot see draft content');
select is((select count(*)::integer from public.helplines
  where name_en = 'SYNTHETIC TEST ONLY'), 1,
  'anonymous visitor sees active verified helplines');
select is((select count(*)::integer from public.helplines
  where name_en = 'SYNTHETIC UNVERIFIED TEST'), 0,
  'anonymous visitor cannot see an unverified helpline');
select ok(not has_table_privilege('anon', 'app_private.lawyer_credentials', 'select'),
  'anonymous visitor has no credential-table grant');
select throws_ok(
  $$select * from public.get_my_contacts()$$,
  '42501',
  null,
  'anonymous users cannot call private contact RPCs'
);

-- Simulate a consent-version bump/revocation for the lawyer until the current version is accepted again.
reset role;
delete from public.consent_acceptances
where user_id = '00000000-0000-0000-0000-000000000103';
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000102';
select is((select count(*)::integer from public.lawyer_public_profiles
  where user_id = '00000000-0000-0000-0000-000000000103'), 0,
  'verified lawyer without current consent is hidden from the directory');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select throws_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000103', 'consultation',
    'Synthetic request to lawyer without current consent.', false,
    '00000000-0000-0000-0000-000000000207', array[]::text[])$$,
  '42501',
  null,
  'citizen cannot target a lawyer who has not accepted current consent'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
with updated_profile as (
    update public.profiles set city = 'Must not be written'
    where user_id = '00000000-0000-0000-0000-000000000103'
    returning user_id
  )
select is((select count(*)::integer from updated_profile),
  0, 'lawyer without current consent cannot modify their profile');
select is((select count(*)::integer from public.get_my_cases()), 0,
  'lawyer without current consent cannot read private case data');
-- This authorization check runs before the consultation fixture is created.
select throws_ok(
  $$select public.decide_consultation_request(
    '00000000-0000-0000-0000-000000000299'::uuid, 'declined', false)$$,
  '42501',
  null,
  'verified lawyer cannot decide a request without current consent'
);
select lives_ok(
  $$select public.record_consent_acceptance('privacy-safety-v1')$$,
  'lawyer can re-accept the current version after a consent version change'
);

-- Two-party phone consent; request creation and decisions are idempotent/atomic.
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
    'consultation', 'Direct insert is forbidden',
    '00000000-0000-0000-0000-000000000202'
  )$$,
  '42501',
  null,
  'clients cannot bypass the request submission RPC'
);
select throws_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000103', 'consultation', 'Synthetic request',
    null, '00000000-0000-0000-0000-000000000203', array[]::text[])$$,
  '22023',
  null,
  'request submission requires an explicit citizen phone-sharing choice'
);
do $$
begin
  perform set_config('haqsathi_test.request_id', public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000103',
    'consultation',
    'Synthetic request description for isolated testing.',
    false,
    '00000000-0000-0000-0000-000000000201',
    array['8', '10']
  )::text, true);
end;
$$;
select is(public.submit_consultation_request(
  '00000000-0000-0000-0000-000000000103',
  'consultation',
  'Synthetic request description for isolated testing.',
  false,
  '00000000-0000-0000-0000-000000000201',
  array['10', '8', '8']
)::text, current_setting('haqsathi_test.request_id'),
  'same idempotency key and normalized payload return the original request');
select throws_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000103', 'consultation',
    'Different payload', false, '00000000-0000-0000-0000-000000000201', array['8', '10'])$$,
  '22023',
  null,
  'idempotency key cannot be reused for different request data'
);
select is((select count(*)::integer from public.get_accepted_contact(
  current_setting('haqsathi_test.request_id')::uuid)), 0,
  'phone remains hidden before request acceptance');
select is((select count(*)::integer from public.consultation_requests), 1,
  'citizen can see their own request');
do $$
declare
  v_report_id uuid;
begin
  insert into public.reports (reporter_id, lawyer_id, reason, details)
  values ('00000000-0000-0000-0000-000000000101',
    '00000000-0000-0000-0000-000000000103', 'synthetic test reason', 'Synthetic details.')
  returning id into v_report_id;
  perform set_config('haqsathi_test.report_id', v_report_id::text, true);
end;
$$;
select is((select count(*)::integer from public.reports), 1,
  'citizen can submit and read a report about a listed lawyer');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000102';
select lives_ok(
  $$select public.record_consent_acceptance('privacy-safety-v1')$$,
  'second synthetic citizen accepts current consent'
);
select lives_ok(
  $$select public.set_my_contacts('+000000102', null)$$,
  'second citizen saves private contact after consent'
);
select is((select count(*)::integer from public.consultation_requests), 0,
  'unrelated citizen cannot see another citizen request');
select is((select count(*)::integer from public.reports), 0,
  'unrelated citizen cannot read another citizen report');
do $$
begin
  perform set_config('haqsathi_test.request_two_id', public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000103', 'legal_issue',
    'Synthetic second request.', false,
    '00000000-0000-0000-0000-000000000202', array[]::text[]
  )::text, true);
end;
$$;
do $$
begin
  perform set_config('haqsathi_test.request_three_id', public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000105', 'consultation',
    'Synthetic request assigned to the second independent lawyer.', false,
    '00000000-0000-0000-0000-000000000208', array[]::text[]
  )::text, true);
end;
$$;

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000104';
select is((select count(*)::integer from public.reports), 1,
  'administrator can review reports');
select throws_ok(
  $$select * from app_private.user_contacts$$,
  '42501',
  null,
  'administrator cannot directly query citizen contact records'
);
select throws_ok(
  $$select * from app_private.case_private$$,
  '42501',
  null,
  'administrator cannot directly query private case notes or fees'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select lives_ok(
  $$select public.set_my_contacts('+000000103', null)$$,
  'verified lawyer can save their own private contact through the RPC'
);
select throws_ok(
  $$select public.create_case(
    current_setting('haqsathi_test.request_id')::uuid,
    'Synthetic private case title', 'Synthetic client name', 'Synthetic court',
    'Synthetic case type', now() + interval '7 days', 60,
    'Private synthetic notes.', 125000, 'unpaid', true)$$,
  '42501',
  null,
  'case creation is rejected until the consultation is accepted'
);
select is((select count(*)::integer from public.case_shares), 0,
  'unaccepted request creates no client projection');
select lives_ok(
  $$select public.decide_consultation_request(
    current_setting('haqsathi_test.request_id')::uuid, 'accepted', true)$$,
  'assigned verified lawyer accepts and explicitly consents to phone sharing'
);
select throws_ok(
  $$select public.decide_consultation_request(
    current_setting('haqsathi_test.request_id')::uuid, 'accepted', true)$$,
  '55000',
  null,
  'a consultation decision cannot be replayed'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select lives_ok(
  $$select public.start_my_phone_sharing(
    current_setting('haqsathi_test.request_id')::uuid)$$,
  'citizen explicitly consents to phone sharing after acceptance'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select is((select count(*)::integer from public.get_accepted_contact(
  current_setting('haqsathi_test.request_id')::uuid)), 1,
  'lawyer sees the citizen phone after acceptance and citizen consent');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select is((select count(*)::integer from public.get_accepted_contact(
  current_setting('haqsathi_test.request_id')::uuid)), 1,
  'citizen sees the lawyer phone after acceptance and lawyer consent');
select lives_ok(
  $$select public.withdraw_my_phone_sharing(
    current_setting('haqsathi_test.request_id')::uuid)$$,
  'citizen can withdraw phone sharing for future access'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select is((select count(*)::integer from public.get_accepted_contact(
  current_setting('haqsathi_test.request_id')::uuid)), 0,
  'citizen phone is no longer available after that citizen withdraws sharing');
select lives_ok(
  $$select public.withdraw_my_phone_sharing(
    current_setting('haqsathi_test.request_id')::uuid)$$,
  'lawyer can withdraw phone sharing for future access'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select is((select count(*)::integer from public.get_accepted_contact(
  current_setting('haqsathi_test.request_id')::uuid)), 0,
  'lawyer phone is no longer available after that lawyer withdraws sharing');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select is((select count(*)::integer from public.get_accepted_contact(
  current_setting('haqsathi_test.request_two_id')::uuid)), 0,
  'a pending consultation does not reveal a counterpart phone');
select throws_ok(
  $$select public.decide_consultation_request(
    current_setting('haqsathi_test.request_three_id')::uuid, 'accepted', false)$$,
  '55000',
  null,
  'first lawyer cannot decide a request assigned to an independent lawyer account'
);
select is((select count(*)::integer from public.case_shares), 0,
  'accepted request alone does not share a case');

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
    'unpaid',
    true
  )::text, true);
end;
$$;
select is((select count(*)::integer from public.case_shares), 1,
  'only an explicit case-sharing choice creates a client projection');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000102';
select is((select count(*)::integer from public.case_shares), 0,
  'a different citizen cannot read the selected client projection');
select is((select count(*)::integer from public.get_my_cases()), 0,
  'citizens cannot use the lawyer-only private case details RPC');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select is((select progress_percent from public.case_shares
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 0::smallint,
  'Filed starts at zero workflow progress');
select throws_ok(
  $$select public.advance_case_stage(
    current_setting('haqsathi_test.case_id')::uuid, 'evidence')$$,
  '22023',
  null,
  'case stage cannot skip an ordered stage'
);
select is(public.advance_case_stage(
  current_setting('haqsathi_test.case_id')::uuid, 'hearing')::text,
  'hearing', 'lawyer can advance exactly one stage');
select is((select progress_percent from public.case_shares
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 20::smallint,
  'Hearing maps to twenty percent workflow progress');
select lives_ok(
  $$select public.update_case(
    current_setting('haqsathi_test.case_id')::uuid,
    'Edited synthetic title', 'Edited private client name', 'Edited synthetic court',
    'Edited synthetic case type', now() + interval '8 days', 120,
    'Edited private notes.', 150000)$$,
  'verified lawyer can edit an open case through its guarded RPC'
);
select is((select title from public.case_shares
  where case_id = current_setting('haqsathi_test.case_id')::uuid),
  'Edited synthetic title', 'case edits synchronize the shared title projection');
select is((select court from public.case_shares
  where case_id = current_setting('haqsathi_test.case_id')::uuid),
  'Edited synthetic court', 'case edits synchronize the shared court projection');
select lives_ok(
  $$select public.post_case_update(
    current_setting('haqsathi_test.case_id')::uuid,
    'Synthetic private-only update.', false)$$,
  'lawyer can add a private update to an open case'
);
select lives_ok(
  $$select public.post_case_update(
    current_setting('haqsathi_test.case_id')::uuid,
    'Synthetic client-visible update.', true)$$,
  'lawyer can add a separately visible update to a shared case'
);
select lives_ok(
  $$select public.mark_case_paid(current_setting('haqsathi_test.case_id')::uuid)$$,
  'lawyer can record an unpaid fee as paid without processing a payment'
);
select is((select payment_status from public.get_my_cases()
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 'paid',
  'lawyer can read fee/payment details for their own case');
select throws_ok(
  $$select public.update_case(
    current_setting('haqsathi_test.case_id')::uuid,
    'Edited synthetic title', 'Edited private client name', 'Edited synthetic court',
    'Edited synthetic case type', now() + interval '8 days', 120,
    'Edited private notes.', 175000)$$,
  '55000',
  null,
  'a paid case fee cannot be rewritten'
);
select lives_ok(
  $$select public.update_case(
    current_setting('haqsathi_test.case_id')::uuid,
    'Paid case title update', 'Edited private client name', 'Edited synthetic court',
    'Edited synthetic case type', now() + interval '8 days', 120,
    'Edited private notes.', 150000)$$,
  'non-financial fields remain editable while a paid case is open'
);
select is(public.advance_case_stage(
  current_setting('haqsathi_test.case_id')::uuid, 'evidence')::text,
  'evidence', 'case advances from Hearing to Evidence');
select is((select progress_percent from public.case_shares
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 40::smallint,
  'Evidence maps to forty percent workflow progress');
select is(public.advance_case_stage(
  current_setting('haqsathi_test.case_id')::uuid, 'arguments')::text,
  'arguments', 'case advances from Evidence to Arguments');
select is((select progress_percent from public.case_shares
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 60::smallint,
  'Arguments maps to sixty percent workflow progress');
select is(public.advance_case_stage(
  current_setting('haqsathi_test.case_id')::uuid, 'judgment')::text,
  'judgment', 'case advances from Arguments to Judgment');
select is((select progress_percent from public.case_shares
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 80::smallint,
  'Judgment maps to eighty percent workflow progress');
select is(public.advance_case_stage(
  current_setting('haqsathi_test.case_id')::uuid, 'closed')::text,
  'closed', 'case closes after Judgment');
select is((select progress_percent from public.case_shares
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 100::smallint,
  'Closed maps to one hundred percent workflow progress');
select throws_ok(
  $$select public.post_case_update(
    current_setting('haqsathi_test.case_id')::uuid, 'No updates after closing.', true)$$,
  '42501',
  null,
  'closed case cannot accept new updates'
);
select throws_ok(
  $$select public.update_case(
    current_setting('haqsathi_test.case_id')::uuid,
    'Closed case title', 'Edited private client name', 'Edited synthetic court',
    'Edited synthetic case type', now(), 120, 'Private notes.', 150000)$$,
  '55000',
  null,
  'closed case cannot be edited'
);

-- The second citizen does not consent to phone sharing; linking a case does not share it.
select lives_ok(
  $$select public.decide_consultation_request(
    current_setting('haqsathi_test.request_two_id')::uuid, 'accepted', true)$$,
  'lawyer explicitly consents to share their number on the second accepted request'
);
select is((select count(*)::integer from public.get_accepted_contact(
  current_setting('haqsathi_test.request_two_id')::uuid)), 0,
  'lawyer cannot see the citizen phone when citizen consent is false');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000102';
select is((select count(*)::integer from public.get_accepted_contact(
  current_setting('haqsathi_test.request_two_id')::uuid)), 1,
  'citizen can see the lawyer number after that lawyer explicitly consents');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
reset role;
delete from public.consent_acceptances
where user_id = '00000000-0000-0000-0000-000000000102';
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select throws_ok(
  $$select public.create_case(
    current_setting('haqsathi_test.request_two_id')::uuid,
    'Synthetic case requires client consent', 'Synthetic private client',
    'Synthetic court', 'Synthetic case type', now(), 30,
    'Private test note.', 25000, 'unpaid', true)$$,
  '42501',
  null,
  'explicit case sharing also requires current client consent'
);
reset role;
insert into public.consent_acceptances (user_id, consent_version)
values ('00000000-0000-0000-0000-000000000102', 'privacy-safety-v1');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
do $$
begin
  perform set_config('haqsathi_test.unshared_case_id', public.create_case(
    current_setting('haqsathi_test.request_two_id')::uuid,
    'Synthetic unshared case', 'Synthetic private client', 'Synthetic court',
    'Synthetic case type', now() + interval '14 days', 30,
    'Synthetic private note.', 25000, 'unpaid', false
  )::text, true);
end;
$$;
select is((select count(*)::integer from public.case_shares), 1,
  'linked request with sharing disabled creates no second client projection');
select throws_ok(
  $$select public.post_case_update(
    current_setting('haqsathi_test.unshared_case_id')::uuid,
    'Must not be visible.', true)$$,
  '22023',
  null,
  'client-visible update is blocked when no share was explicitly created'
);

-- One accepted consultation may link to multiple cases. Withdrawal stops new
-- projection updates while retaining the last shared client history.
do $$
begin
  perform set_config('haqsathi_test.withdrawn_case_id', public.create_case(
    current_setting('haqsathi_test.request_two_id')::uuid,
    'Shared case before withdrawal', 'Synthetic private client', 'Synthetic court',
    'Synthetic case type', now() + interval '21 days', 45,
    'Synthetic private note.', 40000, 'unpaid', true
  )::text, true);
end;
$$;
select is((select count(*)::integer from public.get_my_cases()
  where case_id in (
    current_setting('haqsathi_test.unshared_case_id')::uuid,
    current_setting('haqsathi_test.withdrawn_case_id')::uuid)), 2,
  'one accepted consultation can be linked to multiple cases');
select lives_ok(
  $$select public.post_case_update(
    current_setting('haqsathi_test.withdrawn_case_id')::uuid,
    'Synthetic update shared before withdrawal.', true)$$,
  'lawyer can share an update before withdrawing case access'
);
select lives_ok(
  $$select public.withdraw_case_sharing(
    current_setting('haqsathi_test.withdrawn_case_id')::uuid)$$,
  'lawyer can withdraw future case sharing'
);
select is((select count(*)::integer from public.case_shares
  where case_id = current_setting('haqsathi_test.withdrawn_case_id')::uuid
    and withdrawn_at is not null), 1,
  'case withdrawal is recorded without deleting the shared history');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000102';
select is((select count(*)::integer from public.notifications
  where recipient_id = '00000000-0000-0000-0000-000000000102'
    and kind = 'case_sharing_withdrawn'
    and related_id = current_setting('haqsathi_test.withdrawn_case_id')::uuid), 1,
  'client receives an in-app notice when case sharing is withdrawn');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select is((select public.withdraw_case_sharing(
    current_setting('haqsathi_test.withdrawn_case_id')::uuid)),
  (select withdrawn_at from public.case_shares
    where case_id = current_setting('haqsathi_test.withdrawn_case_id')::uuid),
  'repeating case withdrawal is idempotent');
select lives_ok(
  $$select public.update_case(
    current_setting('haqsathi_test.withdrawn_case_id')::uuid,
    'Private title after withdrawal', 'Synthetic private client', 'Private court after withdrawal',
    'Synthetic case type', now() + interval '28 days', 60, 'Private note.', 40000)$$,
  'lawyer can continue editing the private case after withdrawal'
);
select lives_ok(
  $$select public.advance_case_stage(
    current_setting('haqsathi_test.withdrawn_case_id')::uuid, 'hearing')$$,
  'lawyer can continue case workflow after withdrawal'
);
select throws_ok(
  $$select public.post_case_update(
    current_setting('haqsathi_test.withdrawn_case_id')::uuid,
    'Must not be shared after withdrawal.', true)$$,
  '22023',
  null,
  'case updates cannot be marked client-visible after withdrawal'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000102';
select is((select title from public.case_shares
  where case_id = current_setting('haqsathi_test.withdrawn_case_id')::uuid),
  'Shared case before withdrawal', 'client retains the last shared case snapshot');
select is((select stage::text from public.case_shares
  where case_id = current_setting('haqsathi_test.withdrawn_case_id')::uuid),
  'filed', 'private stage changes do not alter a withdrawn client projection');
select is((select count(*)::integer from public.case_updates
  where case_id = current_setting('haqsathi_test.withdrawn_case_id')::uuid), 1,
  'client retains updates shared before withdrawal');

-- The second lawyer cannot read or mutate the first lawyer's private cases, and
-- the first lawyer cannot read or mutate the second lawyer's case.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000105';
select is((select count(*)::integer from public.get_my_cases()
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 0,
  'second lawyer cannot read the first lawyer private case');
select throws_ok(
  $$select public.update_case(
    current_setting('haqsathi_test.case_id')::uuid,
    'Unauthorized title', 'Synthetic client', 'Synthetic court', 'Synthetic type',
    now(), 30, 'Unauthorized private note.', 125000)$$,
  '55000',
  null,
  'second lawyer cannot mutate the first lawyer private case'
);
select lives_ok(
  $$select public.decide_consultation_request(
    current_setting('haqsathi_test.request_three_id')::uuid, 'accepted', false)$$,
  'second lawyer can decide their own assigned consultation'
);
do $$
begin
  perform set_config('haqsathi_test.second_lawyer_case_id', public.create_case(
    current_setting('haqsathi_test.request_three_id')::uuid,
    'Second lawyer synthetic case', 'Synthetic private client', 'Synthetic court',
    'Synthetic case type', now() + interval '10 days', 30,
    'Second lawyer private notes.', 90000, 'unpaid', true
  )::text, true);
end;
$$;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select is((select count(*)::integer from public.get_my_cases()
  where case_id = current_setting('haqsathi_test.second_lawyer_case_id')::uuid), 0,
  'first lawyer cannot read the second lawyer private case');
select throws_ok(
  $$select public.update_case(
    current_setting('haqsathi_test.second_lawyer_case_id')::uuid,
    'Unauthorized title', 'Synthetic client', 'Synthetic court', 'Synthetic type',
    now(), 30, 'Unauthorized private note.', 90000)$$,
  '55000',
  null,
  'first lawyer cannot mutate the second lawyer private case'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select is((select count(*)::integer from public.case_shares
  where case_id = current_setting('haqsathi_test.second_lawyer_case_id')::uuid), 0,
  'first citizen cannot read the second citizen shared case');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000102';
select is((select count(*)::integer from public.case_shares
  where case_id = current_setting('haqsathi_test.second_lawyer_case_id')::uuid), 1,
  'selected second citizen can read the second lawyer shared case');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';

-- Account inactivity blocks a verified lawyer, while an existing citizen projection survives suspension.
do $$
begin
  perform set_config('haqsathi_test.stale_consent_case_id', public.create_case(
    current_setting('haqsathi_test.request_id')::uuid,
    'Case reserved for stale-consent withdrawal', 'Synthetic private client',
    'Synthetic court', 'Synthetic case type', now() + interval '30 days', 30,
    'Private synthetic notes.', 50000, 'unpaid', true
  )::text, true);
end;
$$;
reset role;
update app_private.account_roles set is_active = false
where user_id = '00000000-0000-0000-0000-000000000103';
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000102';
select is((select count(*)::integer from public.lawyer_public_profiles
  where user_id = '00000000-0000-0000-0000-000000000103'), 0,
  'inactive verified lawyer disappears from the directory');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select throws_ok(
  $$select public.withdraw_case_sharing(
    current_setting('haqsathi_test.case_id')::uuid)$$,
  '42501',
  null,
  'deactivated lawyer account cannot withdraw case sharing'
);
select throws_ok(
  $$select public.advance_case_stage(
    current_setting('haqsathi_test.case_id')::uuid, 'hearing')$$,
  '42501',
  null,
  'inactive lawyer cannot modify an existing case'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select throws_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000103', 'consultation', 'Synthetic inactive target',
    false, '00000000-0000-0000-0000-000000000204', array[]::text[])$$,
  '42501',
  null,
  'citizens cannot send new requests to an inactive lawyer'
);
select is((select count(*)::integer from public.case_shares
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 1,
  'citizen retains read-only access to previously shared case history');
select is((select count(*)::integer from public.case_updates
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 1,
  'citizen retains only the previously shared update after lawyer inactivity');
select throws_ok(
  $$update public.case_shares set title = 'Citizen cannot edit'$$,
  '42501',
  null,
  'citizen case history is read-only'
);

reset role;
update app_private.account_roles set is_active = true
where user_id = '00000000-0000-0000-0000-000000000103';
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
do $$
begin
  perform set_config('haqsathi_test.pending_request_id', public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000103', 'consultation',
    'Synthetic request awaiting a suspended lawyer.', false,
    '00000000-0000-0000-0000-000000000205', array[]::text[]
  )::text, true);
end;
$$;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000104';
select lives_ok(
  $$select public.admin_resolve_report(
    current_setting('haqsathi_test.report_id')::uuid,
    'suspend', 'Synthetic moderation suspension reason')$$,
  'administrator can resolve a report and suspend its verified lawyer atomically'
);
select throws_ok(
  $$select public.admin_resolve_report(
    current_setting('haqsathi_test.report_id')::uuid, 'dismiss', 'Repeated resolution')$$,
  '55000',
  null,
  'resolved report cannot be processed twice'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000104';
select is((select status from public.reports
  where id = current_setting('haqsathi_test.report_id')::uuid), 'action_taken',
  'report resolution records the moderation outcome');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select is((select status from public.get_my_lawyer_application()), 'suspended',
  'suspended lawyer can read their own status and reason');
select is((select suspension_reason from public.get_my_lawyer_application()),
  'Synthetic moderation suspension reason', 'suspension reason is returned to the affected lawyer');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select is((select status::text from public.consultation_requests
  where id = current_setting('haqsathi_test.pending_request_id')::uuid), 'cancelled',
  'lawyer suspension cancels a still-pending consultation');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select throws_ok(
  $$select public.update_case(
    current_setting('haqsathi_test.case_id')::uuid,
    'Suspended edit', 'Synthetic private client', 'Synthetic court',
    'Synthetic case type', now(), 30, 'Private note.', 150000)$$,
  '42501',
  null,
  'suspended lawyer cannot modify cases'
);
select throws_ok(
  $$select public.decide_consultation_request(
    current_setting('haqsathi_test.pending_request_id')::uuid, 'accepted', false)$$,
  '42501',
  null,
  'suspended lawyer cannot accept a pending consultation request'
);
select lives_ok(
  $$select public.withdraw_case_sharing(
    current_setting('haqsathi_test.case_id')::uuid)$$,
  'suspended lawyer can revoke future case sharing'
);
select is((select count(*)::integer from public.get_my_cases()), 0,
  'share withdrawal does not grant a suspended lawyer private case access');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select is((select count(*)::integer from public.notifications
  where recipient_id = '00000000-0000-0000-0000-000000000101'
    and kind = 'consultation_cancelled'
    and related_id = current_setting('haqsathi_test.pending_request_id')::uuid), 1,
  'citizen receives an in-app notification when suspension cancels a request');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000104';
select throws_ok(
  $$select public.admin_get_audit_events(null)$$,
  '22023',
  null,
  'audit pagination rejects a null page limit'
);
select throws_ok(
  $$select public.admin_get_audit_events(0)$$,
  '22023',
  null,
  'audit pagination rejects a zero page limit'
);
select throws_ok(
  $$select public.admin_get_audit_events(101)$$,
  '22023',
  null,
  'audit pagination enforces the maximum page size'
);
select throws_ok(
  $$select public.admin_get_audit_events(10, now(), null)$$,
  '22023',
  null,
  'audit keyset cursor requires both sort values'
);
select is((select count(*)::integer from public.admin_get_audit_events(1)), 1,
  'administrator can request a bounded audit page');
do $$
begin
  perform set_config('haqsathi_test.audit_time',
    (select occurred_at::text from public.admin_get_audit_events(1)), true);
  perform set_config('haqsathi_test.audit_id',
    (select event_id::text from public.admin_get_audit_events(1)), true);
end;
$$;
select is((select count(*)::integer from public.admin_get_audit_events(
  1, current_setting('haqsathi_test.audit_time')::timestamptz,
  current_setting('haqsathi_test.audit_id')::uuid)), 1,
  'audit keyset cursor returns the next page');
select isnt((select event_id::text from public.admin_get_audit_events(
  1, current_setting('haqsathi_test.audit_time')::timestamptz,
  current_setting('haqsathi_test.audit_id')::uuid)),
  current_setting('haqsathi_test.audit_id'),
  'audit keyset page does not repeat the prior event');

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000102';
select is((select count(*)::integer from public.lawyer_public_profiles
  where user_id = '00000000-0000-0000-0000-000000000103'), 0,
  'suspended lawyer disappears from the directory');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select throws_ok(
  $$select * from public.admin_get_audit_events(1)$$,
  '42501',
  null,
  'citizen cannot read administrative audit events'
);
select throws_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000103', 'consultation',
    'Synthetic request to suspended lawyer.', false,
    '00000000-0000-0000-0000-000000000206', array[]::text[])$$,
  '42501',
  null,
  'citizen cannot submit a new request to a suspended lawyer'
);
select is((select count(*)::integer from public.case_shares
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 1,
  'citizen keeps read-only shared case history after lawyer suspension');
select is((select count(*)::integer from public.case_shares
  where case_id = current_setting('haqsathi_test.case_id')::uuid
    and withdrawn_at is not null), 1,
  'suspended-lawyer withdrawal ends future projection updates without deleting client history');
select is((select count(*)::integer from public.notifications
  where recipient_id = '00000000-0000-0000-0000-000000000101'
    and kind = 'case_sharing_withdrawn'
    and related_id = current_setting('haqsathi_test.case_id')::uuid), 1,
  'suspended-lawyer withdrawal sends exactly one notice to the selected client');
select is((select count(*)::integer from public.case_updates
  where case_id = current_setting('haqsathi_test.case_id')::uuid), 1,
  'citizen keeps visible case updates after lawyer suspension');
select is((select count(*)::integer from public.get_accepted_contact(
  current_setting('haqsathi_test.request_id')::uuid)), 0,
  'suspension blocks new access to counterpart phone numbers');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select throws_ok(
  $$select public.admin_reinstate_lawyer(
    '00000000-0000-0000-0000-000000000103', 'Not an administrator', false)$$,
  '42501',
  null,
  'suspended lawyer cannot reinstate their own account'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000104';
select lives_ok(
  $$select public.admin_reinstate_lawyer(
    '00000000-0000-0000-0000-000000000103', 'Synthetic reviewed reinstatement', false)$$,
  'administrator can manually approve lawyer reinstatement'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select is((select status from public.get_my_lawyer_application()), 'verified',
  'manual reinstatement restores verified status');
select is((select is_listed from public.lawyer_public_profiles
  where user_id = '00000000-0000-0000-0000-000000000103'), false,
  'reinstatement does not silently relist a lawyer');
select is((select status::text from public.consultation_requests
  where id = current_setting('haqsathi_test.pending_request_id')::uuid), 'cancelled',
  'reinstatement does not reopen a previously cancelled consultation');
select throws_ok(
  $$select public.decide_consultation_request(
    current_setting('haqsathi_test.pending_request_id')::uuid, 'accepted', false)$$,
  '55000',
  null,
  'reinstated lawyer must receive a new consultation instead of accepting a cancelled one'
);

-- A consent-version change invalidates prior acceptance without deleting its receipt.
reset role;
create or replace function app_private.current_consent_version()
returns text
language sql
immutable
set search_path = ''
as $$
  select 'privacy-safety-v2'::text;
$$;
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select is((select required_consent_version from public.get_my_account_status()), 'privacy-safety-v2',
  'account status reports the new required consent version');
select is((select has_current_consent from public.get_my_account_status()), false,
  'new version invalidates the prior consent acceptance');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000103';
select lives_ok(
  $$select public.withdraw_case_sharing(
    current_setting('haqsathi_test.stale_consent_case_id')::uuid)$$,
  'reinstated lawyer can withdraw a new case share with outdated consent'
);
select lives_ok(
  $$select public.withdraw_case_sharing(
    current_setting('haqsathi_test.stale_consent_case_id')::uuid)$$,
  'case-share withdrawal remains idempotent with outdated consent'
);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select throws_ok(
  $$select public.record_consent_acceptance('privacy-safety-v1')$$,
  '22023',
  null,
  'account cannot accept an obsolete consent version'
);
select throws_ok(
  $$select public.set_my_contacts('+000000101', null)$$,
  '42501',
  null,
  'restricted account operations pause until renewed consent'
);
select lives_ok(
  $$select public.record_consent_acceptance('privacy-safety-v2')$$,
  'account can accept the renewed consent version'
);
select is((select count(*)::integer from public.consent_acceptances
  where user_id = '00000000-0000-0000-0000-000000000101'), 2,
  'renewed consent preserves the prior version receipt');
select is((select has_current_consent from public.get_my_account_status()), true,
  'restricted operations become available after renewed consent');
select is((select count(*)::integer from public.case_shares
  where case_id = current_setting('haqsathi_test.stale_consent_case_id')::uuid
    and withdrawn_at is not null), 1,
  'stale-consent withdrawal preserves the frozen client projection');
select is((select count(*)::integer from public.notifications
  where recipient_id = '00000000-0000-0000-0000-000000000101'
    and kind = 'case_sharing_withdrawn'
    and related_id = current_setting('haqsathi_test.stale_consent_case_id')::uuid), 1,
  'repeated withdrawal during stale consent does not duplicate the client notification');

select * from finish();
rollback;
