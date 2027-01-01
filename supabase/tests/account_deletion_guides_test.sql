begin;
create extension if not exists pgtap with schema extensions;
set local search_path = extensions, public, pg_catalog;
select plan(32);

create function pg_temp.act(p_user uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', coalesce(p_user::text, ''), true);
  perform set_config('request.jwt.claims', json_build_object('sub', p_user)::text, true);
end $$;

insert into auth.users (id, email)
select ('00000000-0000-0000-0000-0000000008' || n)::uuid, 'u' || n || '@haqsathi.test'
from unnest(array['01','02','03','04','05']) as n;
-- 01 citizen, 02 lawyer, 03 admin, 04 citizen, 05 suspended lawyer
insert into public.consent_acceptances (user_id, consent_version)
select id, app_private.current_consent_version() from auth.users where id::text like '%00000000080_';
update public.profiles set display_name = 'Person ' || right(user_id::text, 2);
update app_private.account_roles set role = 'admin' where user_id = '00000000-0000-0000-0000-000000000803';

select pg_temp.act('00000000-0000-0000-0000-000000000802');
select public.submit_lawyer_application('LIC-802', 'Test Bar');
select pg_temp.act('00000000-0000-0000-0000-000000000805');
select public.submit_lawyer_application('LIC-805', 'Test Bar');
select pg_temp.act('00000000-0000-0000-0000-000000000803');
select public.review_lawyer_application('00000000-0000-0000-0000-000000000802', 'approve', null, 'LIC-802');
select public.review_lawyer_application('00000000-0000-0000-0000-000000000805', 'approve', null, 'LIC-805');
update public.lawyer_public_profiles set available = true;

create temp table ids (name text primary key, id uuid);
select pg_temp.act('00000000-0000-0000-0000-000000000801');
insert into ids select 'r1', public.submit_consultation_request('00000000-0000-0000-0000-000000000802', 'consultation', 'Private words', true, gen_random_uuid(), array['10']);
insert into public.question_history (citizen_id, question) values ('00000000-0000-0000-0000-000000000801', 'Private question');
insert into public.reports (reporter_id, lawyer_id, reason, details) values
  ('00000000-0000-0000-0000-000000000801', '00000000-0000-0000-0000-000000000802', 'Open one', 'Open details'),
  ('00000000-0000-0000-0000-000000000801', '00000000-0000-0000-0000-000000000802', 'Closed one', 'Closed details');
select public.set_my_contacts('03000000000', null);
select pg_temp.act('00000000-0000-0000-0000-000000000804');
insert into ids select 'r4', public.submit_consultation_request('00000000-0000-0000-0000-000000000802', 'consultation', 'Other citizen', false, gen_random_uuid());
select pg_temp.act('00000000-0000-0000-0000-000000000802');
select public.decide_consultation_request((select id from ids where name = 'r1'), 'accepted', true);
insert into ids select 'c1', public.create_case((select id from ids where name = 'r1'), 'Case', 'Client typed by lawyer', 'Court', 'Criminal', null, null, 'Notes', 5000, 'unpaid', true);
select public.post_case_update((select id from ids where name = 'c1'), 'Visible', true);
select pg_temp.act('00000000-0000-0000-0000-000000000803');
select public.admin_resolve_report((select id from public.reports where reason = 'Closed one'), 'dismiss', 'No basis');
select public.admin_suspend_lawyer('00000000-0000-0000-0000-000000000805', 'Test suspension');

select ok(not has_function_privilege('anon', 'public.delete_my_account(text)', 'execute'), 'anon cannot delete accounts');
select ok(has_function_privilege('authenticated', 'public.delete_my_account(text)', 'execute'), 'signed-in users can delete themselves');
select ok(not has_table_privilege('authenticated', 'app_private.closed_lawyer_records', 'select'), 'closure records are private');
select pg_temp.act(null);
select throws_ok($$select public.delete_my_account('DELETE')$$, '28000', null, 'authentication is required');
select pg_temp.act('00000000-0000-0000-0000-000000000801');
select throws_ok($$select public.delete_my_account('yes')$$, '22023', null, 'explicit confirmation is required');
select pg_temp.act('00000000-0000-0000-0000-000000000803');
select throws_ok($$select public.delete_my_account('DELETE')$$, '42501', null, 'administrators are not self-deletable');

-- Citizen
select pg_temp.act('00000000-0000-0000-0000-000000000801');
delete from public.consent_acceptances where user_id = '00000000-0000-0000-0000-000000000801';
select lives_ok($$select public.delete_my_account('DELETE')$$, 'a citizen can leave without current consent');
select is_empty($$select 1 from auth.users where id = '00000000-0000-0000-0000-000000000801'$$, 'login is removed');
select is_empty($$select 1 from public.profiles where user_id = '00000000-0000-0000-0000-000000000801'$$, 'profile is removed');
select is_empty($$select 1 from app_private.user_contacts where user_id = '00000000-0000-0000-0000-000000000801'$$, 'contacts are removed');
select is_empty($$select 1 from public.question_history where question = 'Private question'$$, 'questions are removed');
select is_empty($$select 1 from public.consultation_requests where description = 'Private words'$$, 'request text is removed');
select is_empty($$select 1 from public.case_shares$$, 'the shared copy is removed');
select results_eq($$select accepted_request_id, selected_citizen_id from app_private.cases$$, $$values (null::uuid, null::uuid)$$, 'the lawyer case survives unlinked');
select is((select client_name from app_private.case_private), 'Client typed by lawyer', 'the lawyer keeps their own notes');
select results_eq($$select reason, reporter_id, details from public.reports order by reason$$,
  $$values ('Closed one'::text, null::uuid, null::text), ('Open one', null, 'Open details')$$, 'reports are anonymised; closed details are erased');
select is((select count(*) from public.consultation_requests), 1::bigint, 'other citizens are unaffected');

-- Lawyer with an undismissed report and another citizen's pending request
select pg_temp.act('00000000-0000-0000-0000-000000000802');
select lives_ok($$select public.delete_my_account('DELETE')$$, 'a verified lawyer can leave');
select is_empty($$select 1 from app_private.cases$$, 'their cases are removed');
select is_empty($$select 1 from public.lawyer_public_profiles where user_id = '00000000-0000-0000-0000-000000000802'$$, 'their listing is removed');
select is((select count(*) from public.notifications where recipient_id = '00000000-0000-0000-0000-000000000804' and kind = 'consultation_cancelled'), 1::bigint, 'the waiting citizen is told');
select results_eq($$select license_number, was_suspended, undismissed_reports from app_private.closed_lawyer_records$$,
  $$values ('LIC-802'::text, false, 1)$$, 'a reported license leaves a minimal record');

-- Suspended lawyer cannot launder the suspension
select pg_temp.act('00000000-0000-0000-0000-000000000805');
select lives_ok($$select public.delete_my_account('DELETE')$$, 'a suspended lawyer can leave');
select pg_temp.act('00000000-0000-0000-0000-000000000804');
select public.submit_lawyer_application(' lic-805 ', 'Test Bar');
select throws_ok($$select * from public.admin_get_prior_closures('00000000-0000-0000-0000-000000000804')$$, '42501', null, 'only admins see closures');
select pg_temp.act('00000000-0000-0000-0000-000000000803');
select is((select was_suspended from public.admin_get_prior_closures('00000000-0000-0000-0000-000000000804')), true, 'the reviewer sees the earlier suspension');

-- Guides
select is(public.admin_save_guide('arrest', '{"sections":[]}', '{"sections":[]}'), 1, 'first guide draft');
select throws_ok($$select public.admin_save_guide('arrest', '{}', '{"sections":[]}')$$, '22023', null, 'malformed guide is refused');
select throws_ok($$select public.admin_publish_guide('arrest', 1, ' ', current_date)$$, '22023', null, 'a reviewer is required');
set local role anon;
select is_empty($$select 1 from public.guide_versions$$, 'drafts are not public');
reset role;
select lives_ok($$select public.admin_publish_guide('arrest', 1, 'Reviewer', current_date - 1)$$, 'a reviewed guide is published');
set local role anon;
select is((select count(*) from public.guide_versions), 1::bigint, 'the published guide is public');
reset role;
select pg_temp.act('00000000-0000-0000-0000-000000000804');
select throws_ok($$select public.admin_save_guide('arrest', '{"sections":[]}', '{"sections":[]}')$$, '42501', null, 'citizens cannot edit guides');

select * from finish();
rollback;
