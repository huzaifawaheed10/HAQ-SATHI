-- Needs a database without any data, with all migrations applied. Never run it
-- on a hosted project. All rows are synthetic and rolled back at the end.
begin;
create extension if not exists pgtap with schema extensions;
select plan(56);

-- 701 and 702 citizens, 703 and 704 verified lawyers, 705 an administrator.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated',
  'terms-blocks-' || n || '@haqsathi.test', '', now(),
  '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
from generate_series(701, 705) as n;
insert into public.consent_acceptances (user_id, consent_version)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  app_private.current_consent_version()
from generate_series(701, 705) as n;
update app_private.account_roles set role = 'admin'
where user_id = '00000000-0000-0000-0000-000000000705';
update app_private.account_roles set role = 'lawyer'
where user_id in (
  '00000000-0000-0000-0000-000000000703',
  '00000000-0000-0000-0000-000000000704'
);
update public.profiles
set display_name = 'Synthetic ' || right(user_id::text, 3), city = 'Synthetic Town';
insert into app_private.lawyer_credentials (
  lawyer_user_id, submitted_license, bar_council, verified_license, status,
  reviewed_by, reviewed_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  'SYNTHETIC-' || n, 'Synthetic Bar Council', 'SYNTHETIC-' || n,
  'verified'::app_private.lawyer_application_status,
  '00000000-0000-0000-0000-000000000705'::uuid, now()
from generate_series(703, 704) as n;
insert into public.lawyer_public_profiles (user_id, display_name, city, available, is_listed)
select ('00000000-0000-0000-0000-000000000' || n)::uuid, 'Synthetic ' || n,
  'Synthetic City', true, true
from generate_series(703, 704) as n
on conflict (user_id) do update set is_listed = true, available = true,
  display_name = excluded.display_name;

update app_private.user_contacts set phone = '+000000' || right(user_id::text, 3)
where user_id in (
  '00000000-0000-0000-0000-000000000701',
  '00000000-0000-0000-0000-000000000703'
);

select ok(not has_function_privilege('anon', function_name, 'execute'),
  'guests cannot call ' || function_name)
from unnest(array[
  'public.record_terms_acceptance(text)',
  'public.block_person(uuid,uuid,uuid)',
  'public.report_citizen(text,text,uuid,uuid)',
  'public.admin_resolve_citizen_report(uuid,text,text)',
  'public.get_my_suspension_reason()'
]) as function_name;
select ok(not has_table_privilege('authenticated', 'public.citizen_reports', 'select'),
  'reports about citizens are not read from the table');
select ok(not has_table_privilege('authenticated', 'public.blocks', 'insert'),
  'blocks are not written to the table');
select is(
  (select count(*)::integer from cron.job
   where jobname = 'haqsathi-erase-old-records' and active),
  1, 'old records are erased every day');

-- Terms.
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000701';
select is(public.has_accepted_terms(), false, 'nobody starts with accepted terms');
select throws_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000703', 'consultation', 'Synthetic request.',
    false, '00000000-0000-0000-0000-000000000801', array[]::text[])$$,
  'PT428', null, 'a request needs accepted terms');
select throws_ok(
  $$insert into public.reports (reporter_id, lawyer_id, reason)
    values ('00000000-0000-0000-0000-000000000701',
      '00000000-0000-0000-0000-000000000703', 'Synthetic')$$,
  'PT428', null, 'a report needs accepted terms');
select throws_ok(
  $$select public.record_terms_acceptance('terms-v0')$$,
  '22023', null, 'only the current terms can be accepted');
select lives_ok(
  $$select public.record_terms_acceptance('terms-v1')$$, 'the terms are accepted');
select is(public.has_accepted_terms(), true, 'and that shows at once');
select is(
  (select count(*)::integer from public.terms_acceptances
   where terms_version = 'terms-v1' and accepted_at is not null),
  1, 'the version and time are recorded');
do $$
begin
  perform set_config('haqsathi_test.request', public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000703', 'consultation', 'Synthetic request.',
    false, '00000000-0000-0000-0000-000000000801', array[]::text[])::text, true);
end;
$$;

-- The lawyer accepts and opens a case. Sharing needs the lawyer's own terms.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000703';
select lives_ok(
  $$select public.decide_consultation_request(
    current_setting('haqsathi_test.request')::uuid, 'accepted', false)$$,
  'answering a request does not need the terms');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000701';
select lives_ok(
  $$select public.start_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  'the citizen shares a number');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000703';
select throws_ok(
  $$select public.create_case(
    current_setting('haqsathi_test.request')::uuid, 'Synthetic', 'Synthetic client',
    'Synthetic court', 'Synthetic type', now(), 30, null, 0, 'free', true)$$,
  'PT428', null, 'a shared case needs accepted terms');
select lives_ok($$select public.record_terms_acceptance('terms-v1')$$,
  'the lawyer accepts them');
do $$
begin
  perform set_config('haqsathi_test.case', public.create_case(
    current_setting('haqsathi_test.request')::uuid, 'Synthetic', 'Synthetic client',
    'Synthetic court', 'Synthetic type', now(), 30, null, 0, 'free', true)::text, true);
end;
$$;
select lives_ok(
  $$select public.post_case_update(
    current_setting('haqsathi_test.case')::uuid, 'Synthetic shared update.', true)$$,
  'an update is shared');

-- A lawyer reports a citizen.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000701';
select throws_ok(
  $$select public.report_citizen('Synthetic', null,
    current_setting('haqsathi_test.request')::uuid)$$,
  '42501', null, 'a citizen cannot report a citizen');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000704';
select throws_ok(
  $$select public.report_citizen('Synthetic', null,
    current_setting('haqsathi_test.request')::uuid)$$,
  '42501', null, 'another lawyer cannot report from this request');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000703';
select lives_ok(
  $$select public.report_citizen('Threats', 'Synthetic details.',
    null, current_setting('haqsathi_test.case')::uuid)$$,
  'the lawyer reports from the case');
select throws_ok(
  $$select public.report_citizen('Spam', null,
    current_setting('haqsathi_test.request')::uuid)$$,
  'PT409', null, 'one open report per person');
select throws_ok($$select * from public.admin_get_citizen_reports()$$,
  '42501', null, 'only an administrator reads the reports');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000705';
select results_eq(
  $$select citizen_name, lawyer_name, reason from public.admin_get_citizen_reports()$$,
  $$values ('Synthetic 701'::text, 'Synthetic 703'::text, 'Threats'::text)$$,
  'the administrator sees who and why');
select lives_ok(
  $$select public.admin_resolve_citizen_report(
    (select id from public.admin_get_citizen_reports()), 'suspend', 'Synthetic reason.')$$,
  'the administrator suspends the account');
select is((select count(*)::integer from public.admin_get_suspended_citizens()), 1,
  'the account is in the list of suspended citizens');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000701';
select is(public.get_my_suspension_reason(), 'Synthetic reason.',
  'the suspended person sees the reason');
select is((select is_active from public.get_my_account_status()), false,
  'and the account is switched off');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000705';
select lives_ok(
  $$select public.admin_reinstate_citizen(
    '00000000-0000-0000-0000-000000000701', 'Synthetic appeal.')$$,
  'the administrator reinstates it');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000701';
select is((select is_active from public.get_my_account_status()), true,
  'the account works again');
select is(public.get_my_suspension_reason(), null, 'no reason is left');

-- Blocking.
select throws_ok($$select public.block_person()$$,
  '22023', null, 'a block names one request, case or lawyer');
select lives_ok(
  $$select public.block_person(p_case_id => current_setting('haqsathi_test.case')::uuid)$$,
  'the citizen blocks the lawyer from the case');
select is((select count(*)::integer from public.get_my_blocks()), 1,
  'the block is in their list');
select is((select display_name from public.get_my_blocks()), 'Synthetic 703',
  'with the name');
select is(
  (select count(*)::integer from public.lawyer_public_profiles
   where user_id = '00000000-0000-0000-0000-000000000703'),
  0, 'the blocked lawyer is not in the list');
select is(
  (select count(*)::integer from public.case_updates
   where case_id = current_setting('haqsathi_test.case')::uuid),
  1, 'updates already shared stay readable');
select is(
  (select citizen_shares_phone or lawyer_shares_phone
   from public.consultation_requests
   where id = current_setting('haqsathi_test.request')::uuid),
  false, 'no number stays shared');
select throws_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000703', 'consultation', 'Synthetic again.',
    false, '00000000-0000-0000-0000-000000000802', array[]::text[])$$,
  'PT403', null, 'no new request across a block');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000703';
select is((select count(*)::integer from public.blocks), 0,
  'the blocked person is not told');
select throws_ok(
  $$select public.post_case_update(
    current_setting('haqsathi_test.case')::uuid, 'Synthetic later update.', true)$$,
  'PT403', null, 'nothing new is shared across a block');
select lives_ok(
  $$select public.post_case_update(
    current_setting('haqsathi_test.case')::uuid, 'Synthetic own note.', false)$$,
  'the lawyer still writes their own notes');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000701';
select lives_ok(
  $$select public.unblock_person('00000000-0000-0000-0000-000000000703')$$,
  'the citizen unblocks');
do $$
begin
  perform set_config('haqsathi_test.second', public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000704', 'consultation', 'Synthetic request.',
    false, '00000000-0000-0000-0000-000000000803', array[]::text[])::text, true);
end;
$$;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000704';
select lives_ok(
  $$select public.block_person(p_request_id => current_setting('haqsathi_test.second')::uuid)$$,
  'the lawyer blocks the citizen from a request');
reset role;
select is(
  (select status::text from public.consultation_requests
   where id = current_setting('haqsathi_test.second')::uuid),
  'cancelled', 'the open request ends');
select is(
  (select count(*)::integer from public.notifications
   where recipient_id = '00000000-0000-0000-0000-000000000701'
     and related_id = current_setting('haqsathi_test.second')::uuid),
  0, 'without a notice');

-- Deleting an account.
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000701';
select lives_ok(
  $$select public.block_person(p_lawyer_id => '00000000-0000-0000-0000-000000000703')$$,
  'the citizen blocks a lawyer from the profile');
select lives_ok($$select public.delete_my_account()$$, 'the citizen deletes the account');
reset role;
set local request.jwt.claim.sub = '';
select is(
  (select count(*)::integer from public.terms_acceptances
   where user_id = '00000000-0000-0000-0000-000000000701')
  + (select count(*)::integer from public.blocks
   where '00000000-0000-0000-0000-000000000701' in (blocker_id, blocked_id)),
  0, 'accepted terms and blocks are gone');
select is(
  (select count(*)::integer from public.citizen_reports
   where citizen_id = '00000000-0000-0000-0000-000000000701'),
  0, 'the report no longer names the account');
select is((select count(*)::integer from public.citizen_reports), 1,
  'but is kept');
select is(
  (select count(*)::integer from app_private.audit_events
   where target_type = 'citizen'
     and target_id = '00000000-0000-0000-0000-000000000701'),
  0, 'neither does the audit trail');
update app_private.departed_accounts set left_at = now() - interval '3 years';
select lives_ok($$select app_private.purge_departed_records()$$, 'the daily task runs');
select is(
  (select count(*)::integer from public.citizen_reports)
  + (select count(*)::integer from app_private.audit_events where target_type = 'citizen'),
  0, 'what is older than two years is gone');

select * from finish();
rollback;
