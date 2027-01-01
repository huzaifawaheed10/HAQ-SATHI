begin;
create extension if not exists pgtap with schema extensions;
select no_plan();

-- Synthetic fixtures only; everything is rolled back.
insert into auth.users (id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
  'redesign-' || n || '@haqsathi.test', '', now(), '{}', '{}', now(), now()
from unnest(array['301', '302', '303', '304', '305']) as n;
-- 301 and 302 citizens, 303 and 305 lawyers, 304 administrator.
update app_private.account_roles set role = 'admin'
where user_id = '00000000-0000-0000-0000-000000000304';
insert into public.consent_acceptances (user_id, consent_version)
select id, app_private.current_consent_version() from auth.users
where email like 'redesign-%@haqsathi.test';
update public.profiles set display_name = 'Person ' || right(user_id::text, 3)
where user_id in (select id from auth.users where email like 'redesign-%@haqsathi.test');

select is((select count(*)::integer from public.practice_areas), 6, 'six practice areas are seeded');

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000305';
select public.submit_lawyer_application('REDESIGN-305', 'TEST BAR');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000303';
select public.submit_lawyer_application('REDESIGN-303', 'TEST BAR');
update public.lawyer_public_profiles set available = true, city = 'Peshawar', education = 'Test LLB'
where user_id = '00000000-0000-0000-0000-000000000303';
insert into public.lawyer_courts values ('00000000-0000-0000-0000-000000000303', 'Test Court');
insert into public.lawyer_practice_areas
select '00000000-0000-0000-0000-000000000303', id from public.practice_areas where name_en = 'Criminal';
select throws_ok($$select public.get_my_earnings()$$, '42501', null,
  'an unapproved applicant has no earnings access');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000304';
select is(public.admin_get_lawyer_application_detail('00000000-0000-0000-0000-000000000303')
  ->> 'education', 'Test LLB', 'admin review shows a pending applicant''s education');
select is(public.admin_get_lawyer_application_detail('00000000-0000-0000-0000-000000000303')
  -> 'practice_areas', '["Criminal"]'::jsonb, 'admin review shows practice areas');
select public.review_lawyer_application('00000000-0000-0000-0000-000000000303', 'approve', null, 'REDESIGN-303');
select public.review_lawyer_application('00000000-0000-0000-0000-000000000305', 'approve', null, 'REDESIGN-305');

-- Requests with names.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000301';
select set_config('t.request', public.submit_consultation_request(
  '00000000-0000-0000-0000-000000000303', 'legal_issue', 'Synthetic question', true,
  '00000000-0000-0000-0000-000000000401', array['14', '10'])::text, true);
select is((select counterpart_name from public.get_my_consultation_requests()), 'Person 303',
  'citizen sees the lawyer name');
insert into public.question_history (citizen_id, question, matched_article_nos)
values ('00000000-0000-0000-0000-000000000301', 'Synthetic', array['10', '10a']);
insert into public.reports (reporter_id, lawyer_id, reason)
values ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-000000000303', 'Synthetic reason');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000302';
select is((select count(*)::integer from public.get_my_consultation_requests()), 0,
  'an unrelated citizen sees no request');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000305';
select is((select count(*)::integer from public.get_my_consultation_requests()), 0,
  'an unrelated lawyer sees no request');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000303';
select is((select counterpart_name from public.get_my_consultation_requests('sent')), 'Person 301',
  'lawyer sees the client name on a new request');
select is((select article_numbers from public.get_my_consultation_requests()), array['10', '14'],
  'request list includes sorted matched articles');
select is((select count(*)::integer from public.get_my_consultation_requests('accepted')), 0,
  'status filter applies');
select is((select count(*)::integer from public.get_my_consultation_requests(null, 50,
  (select created_at from public.get_my_consultation_requests()),
  (select request_id from public.get_my_consultation_requests()))), 0, 'cursor excludes its own row');
select throws_ok($$select * from public.get_my_consultation_requests(null, 0)$$, '22023', null,
  'page size is bounded');
select throws_ok($$select * from public.get_my_consultation_requests(null, 10, now(), null)$$, '22023', null,
  'half a cursor is rejected');
select is((select count(*)::integer from public.profiles), 1, 'direct profile reads stay owner-only');

-- Cases, sharing state and earnings.
select public.decide_consultation_request(current_setting('t.request')::uuid, 'accepted', true);
select set_config('t.case', public.create_case(current_setting('t.request')::uuid, 'Shared case',
  'Private client label', 'Test Court', 'Criminal', null, 60, 'Secret note', 500000, 'unpaid', true)::text, true);
select set_config('t.paid', public.create_case(null, 'Paid case', 'Someone', 'Test Court', 'Family',
  null, null, null, 300000, 'unpaid', false)::text, true);
select set_config('t.free', public.create_case(null, 'Free case', 'Someone', 'High Court', 'Criminal',
  null, null, null, 0, 'free', false)::text, true);
select public.mark_case_paid(current_setting('t.paid')::uuid);
select public.post_case_update(current_setting('t.case')::uuid, 'Visible update', true);
select public.post_case_update(current_setting('t.case')::uuid, 'Hidden update', false);
select is((select shared_with_name from public.get_my_case_list()
  where case_id = current_setting('t.case')::uuid), 'Person 301', 'case list shows who it is shared with');
select is((select accepted_request_id::text from public.get_my_case_list()
  where case_id = current_setting('t.case')::uuid), current_setting('t.request'), 'case list links its request');
select is((select shared_at from public.get_my_case_list()
  where case_id = current_setting('t.free')::uuid), null::timestamptz, 'an unshared case shows no share');

reset role;
-- Move one payment and one case to an earlier month for boundary checks.
update app_private.case_private
set paid_at = (date_trunc('month', now() at time zone 'Asia/Karachi') - interval '1 second') at time zone 'Asia/Karachi'
where case_id = current_setting('t.paid')::uuid;
update app_private.cases set created_at = now() - interval '45 days'
where id = current_setting('t.paid')::uuid;
set local role authenticated;
select is((public.get_my_earnings() ->> 'received_paisa')::bigint, 300000::bigint, 'received totals paid fees');
select is((public.get_my_earnings() ->> 'outstanding_paisa')::bigint, 500000::bigint, 'outstanding totals unpaid fees');
select is((public.get_my_earnings() ->> 'total_paisa')::bigint, 800000::bigint, 'total is received plus outstanding');
select is((public.get_my_earnings() ->> 'average_fee_paisa')::bigint, 400000::bigint, 'average excludes free cases');
select is((public.get_my_earnings() ->> 'free_cases')::integer, 1, 'free cases are counted');
select is((public.get_my_earnings('month') ->> 'received_paisa')::bigint, 0::bigint,
  'a payment one second before this Karachi month is excluded');
select is((public.get_my_earnings('month') ->> 'total_cases')::integer, 2, 'month filter uses creation date');
select is(jsonb_array_length(public.get_my_earnings() -> 'by_month'), 12, 'chart has twelve months');
select is((public.get_my_earnings() #>> '{by_month,10,received_paisa}')::bigint, 300000::bigint,
  'chart places the payment in the previous Karachi month');
select is(public.get_my_earnings() #>> '{by_type,0,case_type}', 'Criminal', 'types are ordered by case count');
select throws_ok($$select public.get_my_earnings('year')$$, '22023', null, 'unknown period is rejected');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000305';
select is((public.get_my_earnings() ->> 'total_cases')::integer, 0, 'earnings never include another lawyer');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000301';
select throws_ok($$select public.get_my_earnings()$$, '42501', null, 'citizens have no earnings access');
select is((select lawyer_name from public.get_my_shared_cases()), 'Person 303', 'client sees the lawyer name');
select is((select latest_update from public.get_my_shared_cases()), 'Visible update',
  'client never receives a hidden update');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000302';
select is((select count(*)::integer from public.get_my_shared_cases()), 0, 'unrelated citizen sees no shared case');

-- Administration: counts and the report queue.
select throws_ok($$select public.admin_get_overview()$$, '42501', null, 'citizen cannot read the overview');
select throws_ok($$select * from public.admin_get_reports()$$, '42501', null, 'citizen cannot read the report queue');
select throws_ok($$select public.admin_get_lawyer_application_detail('00000000-0000-0000-0000-000000000303')$$,
  '42501', null, 'citizen cannot read application detail');
select throws_ok($$select public.admin_save_helpline(null, 'a', 'b', '1099', 'x', 'https://example.invalid', true, true)$$,
  '42501', null, 'citizen cannot edit helplines');
select throws_ok($$select public.admin_publish_article_version('8C', 1, 'x', current_date - 2)$$,
  '42501', null, 'citizen cannot publish articles');
select throws_ok($$select public.admin_revise_article_summary('8C', 1, 'a', 'b', '{}', '{}')$$,
  '42501', null, 'citizen cannot revise articles');
select throws_ok($$select public.admin_withdraw_article('8C', 'x')$$,
  '42501', null, 'citizen cannot withdraw articles');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000304';
select is((public.admin_get_overview() #>> '{lawyers_by_status,verified}')::integer, 2, 'overview counts lawyers');
select is((public.admin_get_overview() ->> 'open_reports')::integer, 1, 'overview counts open reports');
select is((public.admin_get_overview() #>> '{requests_by_status,accepted}')::integer, 1, 'overview counts requests');
select is(public.admin_get_overview() #>> '{most_matched_articles,1,article_no}', '10A', 'article numbers are normalized');
select is((select lawyer_name || '/' || lawyer_undismissed_reports from public.admin_get_reports()),
  'Person 303/1', 'report queue names the lawyer with a count');

-- Article governance. Synthetic text, not a legal provision.
reset role;
insert into public.article_versions (article_no, version, title, official_text, summary_en, summary_ur, source_url)
values ('8C', 1, 'SYNTHETIC', 'SYNTHETIC EXACT TEXT', 'old', 'old', 'https://example.invalid/source');
set local role authenticated;
select throws_ok($$select public.admin_publish_article_version('8C', 1, 'Reviewer', current_date - 2)$$,
  '55000', null, 'an article without its source reference cannot be published');
reset role;
update public.article_versions set source_file = 'test.pdf', source_page = 1, amendment_label = 'Test'
where article_no = '8C';
set local role authenticated;
select throws_ok($$select public.admin_publish_article_version('8C', 1, ' ', current_date - 2)$$,
  '22023', null, 'publishing requires a reviewer name');
select throws_ok($$select public.admin_publish_article_version('8C', 1, 'Reviewer', current_date + 2)$$,
  '22023', null, 'review date cannot be in the future');
select lives_ok($$select public.admin_publish_article_version('8C', 1, 'Reviewer', current_date - 2)$$, 'admin publishes');
select is(public.admin_revise_article_summary('8C', 1, 'new', 'new', array['k'], '{}'), 2, 'revision creates version two');
select is((select official_text || '/' || status from public.article_versions where article_no = '8C' and version = 2),
  'SYNTHETIC EXACT TEXT/draft', 'revision copies the exact text and starts as a draft');
select throws_ok($$select public.admin_revise_article_summary('8D', 1, 'a', 'b', '{}', '{}')$$,
  '55000', null, 'a missing base version is rejected');
select throws_ok($$update public.article_versions set official_text = 'x'$$, '42501', null,
  'admin cannot edit official text directly');
set local role anon;
select is((select summary_en from public.article_versions where article_no = '8C'), 'old',
  'public still sees only the published version');
select throws_ok($$select public.admin_get_overview()$$, '42501', null, 'anonymous cannot call admin functions');
select throws_ok($$select * from public.get_my_active_sharing()$$, '42501', null, 'anonymous cannot list sharing');
set local role authenticated;
select lives_ok($$select public.admin_publish_article_version('8C', 2, 'Reviewer', current_date - 1)$$, 'revision is published');
select is((select string_agg(status::text, ',' order by version) from public.article_versions where article_no = '8C'),
  'withdrawn,published', 'publishing withdraws the prior version');
select throws_ok($$select public.admin_publish_article_version('8C', 1, 'Reviewer', current_date - 2)$$,
  '55000', null, 'a withdrawn version cannot be republished');
select lives_ok($$select public.admin_withdraw_article('8C', 'Synthetic reason')$$, 'admin withdraws an article');
set local role anon;
select is((select count(*)::integer from public.article_versions where article_no = '8C'), 0,
  'a withdrawn article disappears from public reads');

-- Helplines.
set local role authenticated;
select throws_ok($$select public.admin_save_helpline(null, 'a', 'b', '1099', 'x', 'https://example.invalid', false, true)$$,
  '22023', null, 'an unverified helpline cannot be active');
select throws_ok($$select public.admin_save_helpline(null, 'a', 'b', 'tel;bad', 'x', 'https://example.invalid', true, true)$$,
  '22023', null, 'a non-dialable number is rejected');
select set_config('t.helpline', public.admin_save_helpline(null, 'Synthetic', 'Synthetic', '000',
  'Test', 'https://example.invalid', true, true)::text, true);
set local role anon;
select is((select count(*)::integer from public.helplines where id = current_setting('t.helpline')::uuid), 1,
  'verified active helpline is public');
set local role authenticated;
select lives_ok($$select public.admin_save_helpline(current_setting('t.helpline')::uuid, 'Synthetic', 'Synthetic',
  '15', 'Test', 'https://example.invalid', false, false)$$, 'admin can save a two-digit short code');
set local role anon;
select is((select count(*)::integer from public.helplines where id = current_setting('t.helpline')::uuid), 0,
  'a helpline saved without verification is hidden');
set local role authenticated;
select is((select count(*)::integer from public.admin_get_audit_events(100)
  where action in ('article_summary_revised', 'article_published', 'article_withdrawn',
    'helpline_added', 'helpline_updated')), 6, 'every content change is audited');

-- Suspension: names remain, withdrawal stays reachable, private data does not.
select public.admin_suspend_lawyer('00000000-0000-0000-0000-000000000303', 'Synthetic suspension');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000301';
select is((select counterpart_name from public.get_my_consultation_requests()), 'Person 303',
  'citizen keeps the lawyer name after the lawyer is unlisted');
select is((select count(*)::integer from public.get_my_active_sharing()), 1, 'citizen can find a phone share to withdraw');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000303';
select is((select count(*)::integer from public.get_my_consultation_requests()), 0, 'suspended lawyer reads no requests');
select is((select count(*)::integer from public.get_my_case_list()), 0, 'suspended lawyer reads no private cases');
select throws_ok($$select public.get_my_earnings()$$, '42501', null, 'suspended lawyer reads no earnings');
select is((select string_agg(sharing_kind, ',' order by sharing_kind) from public.get_my_active_sharing()),
  'case,phone', 'suspended lawyer can find both shares to withdraw');
select public.withdraw_case_sharing((select related_id from public.get_my_active_sharing() where sharing_kind = 'case'));
select public.withdraw_my_phone_sharing((select related_id from public.get_my_active_sharing() where sharing_kind = 'phone'));
select is((select count(*)::integer from public.get_my_active_sharing()), 0, 'withdrawn shares leave the list');
reset role;
update app_private.account_roles set is_active = false where user_id = '00000000-0000-0000-0000-000000000301';
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000301';
select is((select count(*)::integer from public.get_my_shared_cases()), 0, 'inactive client reads no shared cases');
select is((select count(*)::integer from public.get_my_consultation_requests()), 0, 'inactive client reads no requests');

select * from finish();
rollback;
