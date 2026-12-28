-- Deleting an account. Run on a disposable local or CI database only: every
-- person and record here is made up and rolled back at the end.
begin;
create extension if not exists pgtap with schema extensions;
select plan(39);

-- 601 and 602 administrators, 611 and 612 citizens, 621 and 623 verified
-- lawyers, 622 a suspended lawyer, 631 a later applicant.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated',
  'leaving-' || n || '@haqsathi.test', '', now(),
  '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
from unnest(array[601, 602, 611, 612, 621, 622, 623, 631]) as n;

-- The terms of use are accepted, so that sharing, requests and reports work.
insert into public.terms_acceptances (user_id, terms_version)
select id, app_private.current_terms_version() from auth.users;
insert into public.consent_acceptances (user_id, consent_version)
select id, app_private.current_consent_version() from auth.users;
update public.profiles set display_name = 'Synthetic ' || right(user_id::text, 3);
update app_private.account_roles set role = 'admin'
where user_id = '00000000-0000-0000-0000-000000000601';
update app_private.account_roles set role = 'lawyer'
where right(user_id::text, 3) in ('621', '622', '623');
update app_private.user_contacts set phone = '0300 0000000'
where right(user_id::text, 3) in ('611', '621');

insert into app_private.lawyer_credentials (
  lawyer_user_id, submitted_license, bar_council, verified_license, status,
  suspension_reason, reviewed_by, reviewed_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid, 'SYNTHETIC-' || n,
  'Synthetic Bar Council', 'SYNTHETIC-' || n,
  (case n when 622 then 'suspended' else 'verified' end)::app_private.lawyer_application_status,
  case n when 622 then 'Synthetic reason.' end,
  '00000000-0000-0000-0000-000000000601', now()
from unnest(array[621, 622, 623]) as n;
insert into public.lawyer_public_profiles (user_id, display_name, city, available, is_listed)
select ('00000000-0000-0000-0000-000000000' || n)::uuid, 'Synthetic ' || n,
  'Synthetic City', true, true
from unnest(array[621, 622, 623]) as n;
insert into public.lawyer_languages (lawyer_user_id, language_code)
values ('00000000-0000-0000-0000-000000000621', 'en');

-- Request 1: 611 to 623, accepted. Request 2: 612 to 621, accepted.
-- Request 3: 612 to 621, waiting.
insert into public.consultation_requests (
  id, citizen_id, lawyer_id, purpose, description, status, decided_at, idempotency_key
) values
  ('00000000-0000-0000-0000-0000000a0001', '00000000-0000-0000-0000-000000000611',
   '00000000-0000-0000-0000-000000000623', 'consultation', 'Synthetic one',
   'accepted', now(), gen_random_uuid()),
  ('00000000-0000-0000-0000-0000000a0002', '00000000-0000-0000-0000-000000000612',
   '00000000-0000-0000-0000-000000000621', 'consultation', 'Synthetic two',
   'accepted', now(), gen_random_uuid()),
  ('00000000-0000-0000-0000-0000000a0003', '00000000-0000-0000-0000-000000000612',
   '00000000-0000-0000-0000-000000000621', 'consultation', 'Synthetic three',
   'sent', null, gen_random_uuid());
insert into public.request_articles (request_id, article_no)
values ('00000000-0000-0000-0000-0000000a0001', '14');

-- Case 1 is 623's, shared with 611. Case 2 is 621's, shared with 612.
insert into app_private.cases (
  id, lawyer_id, accepted_request_id, selected_citizen_id, title, court, case_type
) values
  ('00000000-0000-0000-0000-0000000c0001', '00000000-0000-0000-0000-000000000623',
   '00000000-0000-0000-0000-0000000a0001', '00000000-0000-0000-0000-000000000611',
   'Synthetic case one', 'Synthetic Court', 'Civil'),
  ('00000000-0000-0000-0000-0000000c0002', '00000000-0000-0000-0000-000000000621',
   '00000000-0000-0000-0000-0000000a0002', '00000000-0000-0000-0000-000000000612',
   'Synthetic case two', 'Synthetic Court', 'Civil');
insert into app_private.case_private (case_id, client_name, notes, fee_amount_paisa)
values
  ('00000000-0000-0000-0000-0000000c0001', 'Client one', 'Private', 100),
  ('00000000-0000-0000-0000-0000000c0002', 'Client two', 'Private', 100);
insert into public.case_shares (case_id, lawyer_user_id, citizen_id, title, court, stage)
select id, lawyer_id, selected_citizen_id, title, court, stage from app_private.cases;
insert into public.case_updates (case_id, lawyer_user_id, body, visible_to_client)
select id, lawyer_id, body, visible
from app_private.cases
cross join (values ('Shared update', true), ('Private update', false)) as u (body, visible);

insert into public.reports (reporter_id, lawyer_id, reason) values
  ('00000000-0000-0000-0000-000000000611', '00000000-0000-0000-0000-000000000623', 'By 611'),
  ('00000000-0000-0000-0000-000000000612', '00000000-0000-0000-0000-000000000621', 'About 621'),
  ('00000000-0000-0000-0000-000000000612', '00000000-0000-0000-0000-000000000623', 'Stays');
insert into app_private.audit_events (actor_id, action, target_type, target_id, reason)
select '00000000-0000-0000-0000-000000000601', 'lawyer_application_approve',
  'lawyer', '00000000-0000-0000-0000-000000000' || n, null
from unnest(array[621, 623]) as n;
insert into public.notifications (recipient_id, kind, related_id) values
  ('00000000-0000-0000-0000-000000000611', 'consultation_decided',
   '00000000-0000-0000-0000-0000000a0001'),
  ('00000000-0000-0000-0000-000000000623', 'consultation_received',
   '00000000-0000-0000-0000-0000000a0001');

-- Who may call it ------------------------------------------------------------
select ok(not has_function_privilege('anon', 'public.delete_my_account()', 'execute'),
  'a guest cannot call it');
select ok(not has_function_privilege('authenticated',
  'app_private.purge_departed_records()', 'execute'), 'the app cannot clear old records');

-- The last administrator ------------------------------------------------------
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000601';
select throws_ok('select public.delete_my_account()', '55000', null,
  'the only administrator cannot delete the account');

-- A citizen -------------------------------------------------------------------
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000611';
select lives_ok('select public.delete_my_account()', 'a citizen can delete the account');
select is((select count(*) from public.get_my_account_status()), 0::bigint,
  'a sign-in that is still open finds no account');
reset role;
set local request.jwt.claim.sub = '';
select is(
  (select count(*) from auth.users where id = '00000000-0000-0000-0000-000000000611')
  + (select count(*) from public.profiles where user_id = '00000000-0000-0000-0000-000000000611')
  + (select count(*) from app_private.account_roles where user_id = '00000000-0000-0000-0000-000000000611')
  + (select count(*) from app_private.user_contacts where user_id = '00000000-0000-0000-0000-000000000611')
  + (select count(*) from public.consent_acceptances where user_id = '00000000-0000-0000-0000-000000000611')
  + (select count(*) from public.consultation_requests where citizen_id = '00000000-0000-0000-0000-000000000611')
  + (select count(*) from public.notifications where recipient_id = '00000000-0000-0000-0000-000000000611')
  + (select count(*) from public.case_shares where citizen_id = '00000000-0000-0000-0000-000000000611'),
  0::bigint, 'the account, numbers, requests, notices and consent are gone');
select is((select count(*) from public.notifications
  where related_id = '00000000-0000-0000-0000-0000000a0001'), 0::bigint,
  'no notice points at a request that is gone');
select is(
  (select accepted_request_id is null and selected_citizen_id is null
   from app_private.cases where id = '00000000-0000-0000-0000-0000000c0001'),
  true, 'the case stays with the lawyer, without the link');
select is((select client_name from app_private.case_private
  where case_id = '00000000-0000-0000-0000-0000000c0001'), 'Client one',
  'the lawyer keeps their own record');
select is((select count(*) from public.case_updates
  where case_id = '00000000-0000-0000-0000-0000000c0001'), 2::bigint,
  'and every update of it');
select is((select count(*) from public.reports where reason = 'By 611'
  and reporter_id <> '00000000-0000-0000-0000-000000000611'), 1::bigint,
  'the report stays, without the person');

-- A lawyer --------------------------------------------------------------------
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000621';
select lives_ok('select public.delete_my_account()', 'a lawyer can delete the account');
reset role;
set local request.jwt.claim.sub = '';
select is(
  (select count(*) from auth.users where id = '00000000-0000-0000-0000-000000000621')
  + (select count(*) from public.lawyer_public_profiles where user_id = '00000000-0000-0000-0000-000000000621')
  + (select count(*) from public.lawyer_languages where lawyer_user_id = '00000000-0000-0000-0000-000000000621')
  + (select count(*) from app_private.lawyer_credentials where lawyer_user_id = '00000000-0000-0000-0000-000000000621'),
  0::bigint, 'the public profile and the licence details are gone');
select is(
  (select count(*) from app_private.cases where id = '00000000-0000-0000-0000-0000000c0002')
  + (select count(*) from app_private.case_private where case_id = '00000000-0000-0000-0000-0000000c0002'),
  0::bigint, 'the private case, notes and fee are gone');
select is((select string_agg(body, ',') from public.case_updates
  where case_id = '00000000-0000-0000-0000-0000000c0002'), 'Shared update',
  'the update that was shared stays, the private one does not');
select is((select withdrawn_at is not null from public.case_shares
  where case_id = '00000000-0000-0000-0000-0000000c0002'), true,
  'sharing has stopped');
select results_eq(
  $$select right(id::text, 5), status::text from public.consultation_requests
    where citizen_id = '00000000-0000-0000-0000-000000000612'
      and lawyer_id <> '00000000-0000-0000-0000-000000000621'
    order by id$$,
  $$values ('a0002', 'accepted'), ('a0003', 'cancelled')$$,
  'the client keeps both requests, the one without an answer is cancelled');
select results_eq(
  $$select kind::text, right(related_id::text, 5) from public.notifications
    where recipient_id = '00000000-0000-0000-0000-000000000612'
    order by kind::text$$,
  $$values ('consultation_cancelled', 'a0003'), ('contact_unavailable', null)$$,
  'and is told once about each');
select is((select count(*) from public.reports where reason = 'About 621'
  and lawyer_id <> '00000000-0000-0000-0000-000000000621'), 1::bigint,
  'the report about the lawyer stays');
select is((select count(*) from app_private.audit_events
  where target_id = '00000000-0000-0000-0000-000000000621'), 0::bigint,
  'no admin action still names the account');
select is((select count(*) from app_private.audit_events where target_type = 'lawyer'),
  2::bigint, 'and no admin action is lost');
select is((select count(*) from app_private.departed_suspensions), 0::bigint,
  'nothing about the licence is kept for a lawyer who was not suspended');

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000612';
select is((select count(*) from public.case_updates), 1::bigint,
  'the client can still read the shared update');
select is((select count(*) from public.case_shares), 1::bigint,
  'and the shared case');

-- A suspended lawyer ----------------------------------------------------------
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000622';
select lives_ok('select public.delete_my_account()', 'a suspended lawyer can leave');
reset role;
set local request.jwt.claim.sub = '';
select is(
  (select submitted_license || '|' || reason from app_private.departed_suspensions),
  'SYNTHETIC-622|Synthetic reason.', 'the licence number and the reason are kept');

insert into app_private.lawyer_credentials (lawyer_user_id, submitted_license, bar_council)
values ('00000000-0000-0000-0000-000000000631', ' synthetic-622 ', 'Synthetic Bar Council');

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000601';
select is(
  (select lawyer_user_id::text || '|' || reason from public.admin_get_former_suspensions()),
  '00000000-0000-0000-0000-000000000631|Synthetic reason.',
  'the administrator sees it when the licence number is sent again');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000612';
select throws_ok('select * from public.admin_get_former_suspensions()', '42501', null,
  'nobody else does');

-- A second administrator can leave --------------------------------------------
reset role;
set local request.jwt.claim.sub = '';
update app_private.account_roles set role = 'admin'
where user_id = '00000000-0000-0000-0000-000000000602';
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000601';
select lives_ok('select public.delete_my_account()',
  'an administrator can leave when there is another one');
reset role;
set local request.jwt.claim.sub = '';
select is((select count(*) from app_private.lawyer_credentials
  where reviewed_by = '00000000-0000-0000-0000-000000000601'), 0::bigint,
  'a reviewed licence no longer names them');
select is((select count(*) from app_private.audit_events
  where actor_id = '00000000-0000-0000-0000-000000000601'), 0::bigint,
  'nor does an admin action');
select is((select count(*) from app_private.audit_events where target_type = 'lawyer'),
  2::bigint, 'the actions themselves stay');

-- After two years -------------------------------------------------------------
select app_private.purge_departed_records();
select is((select count(*) from public.reports), 3::bigint,
  'nothing is cleared before two years');
update app_private.departed_accounts set left_at = now() - interval '2 years 1 day';
select app_private.purge_departed_records();
select is((select string_agg(reason, ',') from public.reports), 'Stays',
  'reports by or about a person who left are cleared');
select is((select count(*) from app_private.audit_events), 0::bigint,
  'and admin actions about or by them');
select is((select count(*) from app_private.departed_suspensions), 0::bigint,
  'and the licence number of a suspension');
select is((select count(*) from app_private.departed_accounts), 0::bigint,
  'and the note that they left');
select is((select count(*) from public.consultation_requests), 2::bigint,
  'the requests of people who stayed are not touched');
select is((select count(*) from public.case_updates
  where case_id = '00000000-0000-0000-0000-0000000c0002'), 1::bigint,
  'nor what was shared with them');

select * from finish();
rollback;
