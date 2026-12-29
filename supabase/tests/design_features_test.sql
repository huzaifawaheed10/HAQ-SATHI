-- Needs a database without any data, with all migrations applied. Never run it
-- on a hosted project. All rows are synthetic and rolled back at the end.
begin;
create extension if not exists pgtap with schema extensions;
select plan(166);

-- 901, 902 and 906 citizens, 903 and 904 verified lawyers, 905 an
-- administrator, 907 someone who applies as a lawyer.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
select ('00000000-0000-0000-0000-000000000' || n)::uuid,
  '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated',
  'design-features-' || n || '@haqsathi.test', '', now(),
  '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
from generate_series(901, 907) as n;
insert into public.consent_acceptances (user_id, consent_version)
select id, app_private.current_consent_version() from auth.users;
insert into public.terms_acceptances (user_id, terms_version)
select id, app_private.current_terms_version() from auth.users;
update app_private.account_roles set role = 'admin'
where user_id = '00000000-0000-0000-0000-000000000905';
update app_private.account_roles set role = 'lawyer'
where user_id in (
  '00000000-0000-0000-0000-000000000903',
  '00000000-0000-0000-0000-000000000904'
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
  '00000000-0000-0000-0000-000000000905'::uuid, now()
from generate_series(903, 904) as n;
insert into public.lawyer_public_profiles (user_id, display_name, city, available, is_listed)
select ('00000000-0000-0000-0000-000000000' || n)::uuid, 'Synthetic ' || n,
  'Synthetic City', true, true
from generate_series(903, 904) as n;

-- The words of a file name: the account, the case and the file.
create function pg_temp.account(n integer) returns text language sql as $$
  select '00000000-0000-0000-0000-000000000' || n
$$;
create function pg_temp.file(n integer) returns text language sql as $$
  select '00000000-0000-0000-0000-0000000009' || lpad(n::text, 2, '0')
$$;
create function pg_temp.note(owner integer, n integer) returns text language sql as $$
  select pg_temp.account(owner) || '/' || current_setting('haqsathi_test.case') || '/'
    || pg_temp.file(n) || '.m4a'
$$;
create function pg_temp.card(owner integer, n integer) returns text language sql as $$
  select pg_temp.account(owner) || '/' || pg_temp.file(n) || '.jpg'
$$;

-- Who can call and write what ------------------------------------------------

select ok(not has_function_privilege('anon', function_name, 'execute'),
  'guests cannot call ' || function_name)
from unnest(array[
  'public.rate_lawyer(uuid,integer)',
  'public.save_case_voice_note(uuid,text,integer)',
  'public.remove_case_voice_note(uuid)',
  'public.submit_lawyer_application(text,text,text,text,text,text,bigint)',
  'public.admin_get_searched_articles()',
  'public.admin_get_flagged_lawyers()',
  'public.admin_get_log_summary()',
  'public.admin_save_helpline(uuid,text,text,text,text,text,text,text)',
  'public.admin_remove_helpline(uuid)',
  'public.admin_save_article_review(text,text,date,text)',
  'public.admin_remove_article_review(text)'
]) as function_name;
select ok(not has_table_privilege('authenticated', table_name, 'insert, update, delete'),
  'nobody writes to ' || table_name)
from unnest(array[
  'public.lawyer_ratings', 'public.case_voice_notes', 'public.article_reviews',
  'public.helplines', 'app_private.question_counts', 'app_private.article_searches'
]) as table_name;
select ok(not has_table_privilege('authenticated', table_name, 'select'),
  'the app cannot read ' || table_name)
from unnest(array['app_private.question_counts', 'app_private.article_searches'])
  as table_name;
select ok(
  not has_column_privilege('authenticated', 'public.lawyer_public_profiles', column_name,
    'update'),
  'a lawyer cannot write ' || column_name)
from unnest(array['rating_count', 'rating_sum', 'rating_average', 'cases_handled'])
  as column_name;
select hasnt_function('public', 'submit_lawyer_application', array['text', 'text', 'text'],
  'the application without the education is gone');
select results_eq(
  $$select id, public, file_size_limit, allowed_mime_types
    from storage.buckets where id in ('voice-notes', 'bar-cards') order by id$$,
  $$values ('bar-cards', false, 2097152::bigint, array['image/jpeg']),
    ('voice-notes', false, 1048576::bigint, array['audio/mp4'])$$,
  'both buckets are private, with a limit and one kind of file');

-- Ratings --------------------------------------------------------------------

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
do $$
begin
  perform set_config('haqsathi_test.request', public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000903', 'consultation', 'Synthetic request.',
    true, '00000000-0000-0000-0000-000000000991', array['10'])::text, true);
end;
$$;
select public.set_my_contacts('+000000901', null);
select throws_ok(
  $$select public.rate_lawyer(current_setting('haqsathi_test.request')::uuid, 5)$$,
  '42501', null, 'nobody rates before the lawyer accepted');

-- "Share my phone number if the lawyer accepts" was on for this request.
select results_eq(
  $$select can_share, shares_phone from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)$$,
  $$values (false, false)$$, 'the number is not shared while the request waits');
select is(
  public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000903', 'consultation', 'Synthetic request.',
    true, '00000000-0000-0000-0000-000000000991', array['10']),
  current_setting('haqsathi_test.request')::uuid, 'sent twice, it is one request');
select throws_ok(
  $$select public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000903', 'consultation', 'Synthetic request.',
    false, '00000000-0000-0000-0000-000000000991', array['10'])$$,
  '22023', null, 'but not with the other choice');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000903';
select is(
  (select other_phone from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)),
  null, 'the lawyer does not get it before accepting');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000903';
select lives_ok(
  $$select public.decide_consultation_request(
    current_setting('haqsathi_test.request')::uuid, 'accepted', true)$$,
  'the lawyer accepts');
select is(
  (select other_phone from public.get_my_phone_sharing(
    current_setting('haqsathi_test.request')::uuid)),
  '+000000901', 'then the lawyer gets the number');
select throws_ok(
  $$select public.rate_lawyer(current_setting('haqsathi_test.request')::uuid, 5)$$,
  '42501', null, 'a lawyer cannot rate');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000902';
select throws_ok(
  $$select public.rate_lawyer(current_setting('haqsathi_test.request')::uuid, 1)$$,
  '42501', null, 'someone else cannot rate with this request');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
select throws_ok(
  format('select public.rate_lawyer(%L, %L)',
    current_setting('haqsathi_test.request'), wrong),
  '22023', null, 'not a rating: ' || coalesce(wrong::text, 'nothing'))
from unnest(array[0, 6, null]) as wrong;
select is(
  (select rating_average from public.lawyer_public_profiles
   where user_id = '00000000-0000-0000-0000-000000000903'),
  null::numeric, 'without a rating there is no average');
select lives_ok(
  $$select public.rate_lawyer(current_setting('haqsathi_test.request')::uuid, 4)$$,
  'the citizen rates after the acceptance');
select throws_ok(
  $$select public.rate_lawyer(current_setting('haqsathi_test.request')::uuid, 5)$$,
  'PT409', null, 'only once');
select results_eq(
  $$select lawyer_id, stars::integer from public.lawyer_ratings$$,
  $$values ('00000000-0000-0000-0000-000000000903'::uuid, 4)$$,
  'the citizen sees the own rating');

-- A second citizen whose request ended before the rating.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000902';
do $$
begin
  perform set_config('haqsathi_test.second', public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000903', 'consultation', 'Synthetic request.',
    false, gen_random_uuid(), array[]::text[])::text, true);
end;
$$;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000903';
select lives_ok(
  $$select public.decide_consultation_request(
    current_setting('haqsathi_test.second')::uuid, 'accepted', false)$$,
  'the lawyer accepts a second request');
select results_eq(
  $$select citizen_shares_phone, lawyer_shares_phone from public.consultation_requests
    where id = current_setting('haqsathi_test.second')::uuid$$,
  $$values (false, false)$$, 'without that choice, accepting shares nothing');
select is_empty($$select 1 from public.lawyer_ratings$$,
  'the lawyer does not see who rated');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000902';
select lives_ok(
  $$select public.end_consultation_request(
    current_setting('haqsathi_test.second')::uuid)$$,
  'the second request ends');
select lives_ok(
  $$select public.rate_lawyer(current_setting('haqsathi_test.second')::uuid, 5)$$,
  'a request that was accepted once is enough');
select results_eq(
  $$select rating_count, rating_sum, rating_average from public.lawyer_public_profiles
    where user_id = '00000000-0000-0000-0000-000000000903'$$,
  $$values (2, 9, 4.50::numeric)$$,
  'the profile has the number and the average');

-- A request that was declined.
do $$
begin
  perform set_config('haqsathi_test.declined', public.submit_consultation_request(
    '00000000-0000-0000-0000-000000000904', 'consultation', 'Synthetic request.',
    true, gen_random_uuid(), array[]::text[])::text, true);
end;
$$;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000904';
do $$
begin
  perform public.decide_consultation_request(
    current_setting('haqsathi_test.declined')::uuid, 'declined', false);
end;
$$;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000902';
select throws_ok(
  $$select public.rate_lawyer(current_setting('haqsathi_test.declined')::uuid, 1)$$,
  '42501', null, 'a lawyer who declined cannot be rated');
select results_eq(
  $$select status::text, citizen_shares_phone from public.consultation_requests
    where id = current_setting('haqsathi_test.declined')::uuid$$,
  $$values ('declined', false)$$, 'a declined request shares nothing');

-- Cases and voice notes ------------------------------------------------------

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000903';
do $$
begin
  perform set_config('haqsathi_test.case', public.create_case(
    current_setting('haqsathi_test.request')::uuid, 'Synthetic', 'Synthetic client',
    'Synthetic court', 'Synthetic type', now(), 30, null, 0, 'free', true)::text, true);
  perform set_config('haqsathi_test.private_case', public.create_case(
    null, 'Synthetic private', 'Synthetic client',
    'Synthetic court', 'Synthetic type', now(), 30, null, 0, 'free', false)::text, true);
end;
$$;
select is(
  (select cases_handled from public.lawyer_public_profiles
   where user_id = '00000000-0000-0000-0000-000000000903'),
  2, 'the profile counts the cases');

select throws_ok(
  $$select public.save_case_voice_note(
    current_setting('haqsathi_test.case')::uuid, pg_temp.note(903, 1), 24)$$,
  '55000', null, 'a voice note needs its file');
select lives_ok(
  $$insert into storage.objects (bucket_id, name) values ('voice-notes', pg_temp.note(903, 1))$$,
  'the lawyer uploads it');
select throws_ok(
  format($$insert into storage.objects (bucket_id, name) values ('voice-notes', %L)$$, wrong),
  '42501', null, 'not a voice note: ' || wrong)
from unnest(array[
  pg_temp.note(904, 2),
  pg_temp.account(903) || '/' || pg_temp.account(999) || '/' || pg_temp.file(2) || '.m4a',
  pg_temp.account(903) || '/' || pg_temp.file(2) || '.m4a',
  replace(pg_temp.note(903, 2), '.m4a', '.mp3')
]) as wrong;
select throws_ok(
  format('select public.save_case_voice_note(%L, %L, %L)',
    current_setting('haqsathi_test.case'), pg_temp.note(903, 1), wrong),
  '22023', null, 'not a length: ' || coalesce(wrong::text, 'nothing'))
from unnest(array[0, 61, null]) as wrong;
select throws_ok(
  $$select public.save_case_voice_note(
    current_setting('haqsathi_test.private_case')::uuid, pg_temp.note(903, 1), 24)$$,
  '22023', null, 'the file of another case is refused');

-- The client has read the notice about the case.
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
update public.notifications set read_at = now()
where recipient_id = '00000000-0000-0000-0000-000000000901';
select is_empty($$select 1 from storage.objects$$,
  'the client does not see a file that is not saved yet');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000903';
select is(
  public.save_case_voice_note(
    current_setting('haqsathi_test.case')::uuid, pg_temp.note(903, 1), 24),
  null::text, 'the lawyer saves the voice note');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
select results_eq(
  $$select case_id, seconds::integer from public.case_voice_notes$$,
  $$select current_setting('haqsathi_test.case')::uuid, 24$$,
  'the client sees that there is a voice note');
select results_eq(
  $$select name from storage.objects$$,
  $$select pg_temp.note(903, 1)$$,
  'and can load its file');
select is(
  (select count(*)::integer from public.notifications
   where kind = 'case_update_shared' and read_at is null),
  1, 'the client gets a notice');
select throws_ok(
  $$insert into storage.objects (bucket_id, name) values ('voice-notes', pg_temp.note(903, 2))$$,
  '42501', null, 'the client cannot add a voice note');

select set_config('request.jwt.claim.sub', pg_temp.account(other), true)
from unnest(array[902]) as other;
select is_empty($$select 1 from public.case_voice_notes$$,
  'another citizen does not see the voice note');
select is_empty($$select 1 from storage.objects$$,
  'and cannot load the file');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000904';
select is_empty($$select 1 from public.case_voice_notes$$,
  'another lawyer does not see the voice note');
select is_empty($$select 1 from storage.objects$$,
  'and cannot load the file');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000905';
select is_empty($$select 1 from storage.objects$$,
  'an administrator cannot load it either');
set local role anon;
set local request.jwt.claim.sub = '';
select is_empty($$select 1 from storage.objects$$, 'nor can a guest');

-- A new voice note replaces the first one.
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000903';
insert into storage.objects (bucket_id, name) values ('voice-notes', pg_temp.note(903, 2));
select is(
  public.save_case_voice_note(
    current_setting('haqsathi_test.case')::uuid, pg_temp.note(903, 2), 60),
  pg_temp.note(903, 1), 'saving a new one names the old file');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
select results_eq(
  $$select name from storage.objects$$,
  $$select pg_temp.note(903, 2)$$,
  'the client loads the new file only');
select is(
  (select count(*)::integer from public.notifications
   where kind = 'case_update_shared' and read_at is null),
  1, 'one unread notice about a case is enough');

-- Deleting a file: only an own one.
set local storage.allow_delete_query = 'true';
delete from storage.objects;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000903';
select is((select count(*)::integer from storage.objects), 2,
  'the client cannot delete a file');
delete from storage.objects where name = pg_temp.note(903, 1);
select is((select count(*)::integer from storage.objects), 1,
  'the lawyer deletes the old file');

-- After the lawyer stopped sharing.
select lives_ok(
  $$select public.withdraw_case_sharing(current_setting('haqsathi_test.case')::uuid)$$,
  'the lawyer stops sharing');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
select is((select count(*)::integer from storage.objects), 1,
  'the client keeps what was shared');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000903';
insert into storage.objects (bucket_id, name) values ('voice-notes', pg_temp.note(903, 3));
select is(
  public.save_case_voice_note(
    current_setting('haqsathi_test.case')::uuid, pg_temp.note(903, 3), 5),
  pg_temp.note(903, 2), 'the lawyer records a new one');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
select is_empty($$select 1 from public.case_voice_notes$$,
  'the client does not see a voice note from after that');
select is_empty($$select 1 from storage.objects$$, 'nor a file');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000903';
select is(
  public.remove_case_voice_note(current_setting('haqsathi_test.case')::uuid),
  pg_temp.note(903, 3), 'removing it names the file');
select is_empty($$select 1 from public.case_voice_notes$$, 'the voice note is gone');
delete from storage.objects;

-- With a client who blocked the lawyer.
reset role;
update public.case_shares set withdrawn_at = null;
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
do $$
begin
  perform public.block_person(p_case_id => current_setting('haqsathi_test.case')::uuid);
end;
$$;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000903';
insert into storage.objects (bucket_id, name) values ('voice-notes', pg_temp.note(903, 4));
select throws_ok(
  $$select public.save_case_voice_note(
    current_setting('haqsathi_test.case')::uuid, pg_temp.note(903, 4), 5)$$,
  'PT403', null, 'nothing is shared with someone who blocked the lawyer');
-- A closed case takes no voice note.
do $$
begin
  for stage in 1..5 loop
    perform public.advance_case_stage(
      current_setting('haqsathi_test.case')::uuid,
      (enum_range(null::public.case_stage))[stage + 1]);
  end loop;
end;
$$;
select throws_ok(
  $$insert into storage.objects (bucket_id, name) values ('voice-notes', pg_temp.note(903, 5))$$,
  '42501', null, 'a closed case takes no voice note');
delete from storage.objects;

-- The application with the photo of the bar card ------------------------------

reset role;
insert into public.practice_areas (name_en, name_ur, is_active) values
  ('Synthetic area', 'Synthetic', true), ('Synthetic other area', 'Synthetic', true),
  ('Synthetic old area', 'Synthetic', false);
create function pg_temp.area(name text) returns bigint language sql as $$
  select id from public.practice_areas where name_en = name
$$;
select set_config('haqsathi_test.area', pg_temp.area('Synthetic area')::text, true),
  set_config('haqsathi_test.other_area', pg_temp.area('Synthetic other area')::text, true),
  set_config('haqsathi_test.old_area', pg_temp.area('Synthetic old area')::text, true);
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000907';
select throws_ok(
  $$select public.submit_lawyer_application('Synthetic Applicant', 'SYNTHETIC-907',
    'Synthetic Bar Council', 'Synthetic degree', pg_temp.card(907, 1))$$,
  '22023', null, 'a photo that is not there cannot be named');
select lives_ok(
  $$insert into storage.objects (bucket_id, name) values ('bar-cards', pg_temp.card(907, 1))$$,
  'the applicant uploads the photo');
select throws_ok(
  format($$insert into storage.objects (bucket_id, name) values ('bar-cards', %L)$$, wrong),
  '42501', null, 'not an own photo: ' || wrong)
from unnest(array[
  pg_temp.card(901, 1), replace(pg_temp.card(907, 2), '.jpg', '.pdf'), 'card.jpg'
]) as wrong;
select throws_ok(
  format($$select public.submit_lawyer_application('Synthetic Applicant', 'SYNTHETIC-907',
    'Synthetic Bar Council', %L)$$, wrong),
  '22023', null, 'not an education')
from unnest(array[' ', repeat('x', 301)]) as wrong;
select throws_ok(
  format($$select public.submit_lawyer_application('Synthetic Applicant', 'SYNTHETIC-907',
    'Synthetic Bar Council', p_city => %L)$$, wrong),
  '22023', null, 'not a city')
from unnest(array[' ', repeat('x', 121)]) as wrong;
select throws_ok(
  format($$select public.submit_lawyer_application('Synthetic Applicant', 'SYNTHETIC-907',
    'Synthetic Bar Council', p_practice_area_id => %s)$$, wrong),
  '22023', null, 'not a practice area')
from unnest(array['-1', current_setting('haqsathi_test.old_area')]) as wrong;
select lives_ok(
  $$select public.submit_lawyer_application('Synthetic Applicant', 'SYNTHETIC-907',
    'Synthetic Bar Council', ' Synthetic degree ', pg_temp.card(907, 1),
    ' Synthetic City ', current_setting('haqsathi_test.area')::bigint)$$,
  'the application is sent');
select results_eq(
  $$select education, bar_card_path, practice_area_id
    from public.get_my_lawyer_application()$$,
  $$select 'Synthetic degree', pg_temp.card(907, 1),
    current_setting('haqsathi_test.area')::bigint$$,
  'the applicant sees all of it again');
select results_eq(
  $$select city from public.profiles$$, $$values ('Synthetic City')$$,
  'the city is saved in the profile');
select is_empty(
  $$select 1 from public.lawyer_practice_areas
    where lawyer_user_id <> '00000000-0000-0000-0000-000000000907'$$,
  'and nobody else got a practice area');
select throws_ok(
  $$insert into storage.objects (bucket_id, name) values ('bar-cards', pg_temp.card(907, 2))$$,
  '42501', null, 'no other photo while the application waits');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
select is_empty($$select 1 from storage.objects$$, 'another citizen does not see the photo');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000903';
select is_empty($$select 1 from storage.objects$$, 'nor does a lawyer');

select is_empty(
  $$select 1 from public.lawyer_practice_areas$$,
  'the practice area of an applicant is not public');

reset role;
insert into public.lawyer_courts (lawyer_user_id, court_name) values
  ('00000000-0000-0000-0000-000000000907', 'Synthetic court B'),
  ('00000000-0000-0000-0000-000000000907', 'Synthetic court A');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000905';
select results_eq(
  $$select city, education, areas_en, courts, bar_card_path
    from public.admin_get_lawyer_applications('pending')$$,
  $$select 'Synthetic City', 'Synthetic degree', array['Synthetic area'],
    array['Synthetic court A', 'Synthetic court B'], pg_temp.card(907, 1)$$,
  'the administrator sees what to compare');
select results_eq(
  $$select name from storage.objects$$, $$select pg_temp.card(907, 1)$$,
  'and the photo');
delete from storage.objects;
select is((select count(*)::integer from storage.objects), 1,
  'but cannot delete it');

-- Sent again without education and photo, as an older app does it.
select lives_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000907', 'reject', 'Synthetic reason')$$,
  'the application is rejected');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000907';
select lives_ok(
  $$insert into storage.objects (bucket_id, name) values ('bar-cards', pg_temp.card(907, 2))$$,
  'then a new photo is possible');
select lives_ok(
  $$select public.submit_lawyer_application('Synthetic Applicant', 'SYNTHETIC-907',
    'Synthetic Bar Council')$$,
  'the call with three values still works');
select results_eq(
  $$select education, bar_card_path, practice_area_id
    from public.get_my_lawyer_application()$$,
  $$select 'Synthetic degree', null::text, current_setting('haqsathi_test.area')::bigint$$,
  'the education and the area stay, and the photo is not named any more');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000905';
select lives_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000907', 'reject', 'Synthetic reason')$$,
  'it is rejected again');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000907';
select lives_ok(
  $$select public.submit_lawyer_application('Synthetic Applicant', 'SYNTHETIC-907',
    'Synthetic Bar Council',
    p_practice_area_id => current_setting('haqsathi_test.other_area')::bigint)$$,
  'and sent with another area');
select results_eq(
  $$select practice_area_id from public.lawyer_practice_areas
    where lawyer_user_id = '00000000-0000-0000-0000-000000000907'$$,
  $$select current_setting('haqsathi_test.other_area')::bigint$$,
  'which takes the place of the first');

-- Questions ------------------------------------------------------------------

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
insert into public.question_history (citizen_id, question, matched_article_nos)
select '00000000-0000-0000-0000-000000000901', 'Synthetic question', array['10', '14', '10']
from generate_series(1, 5);
insert into public.question_history (citizen_id, question, matched_article_nos, created_at)
values
  ('00000000-0000-0000-0000-000000000901', 'Synthetic, older', array['10a'],
    now() - interval '40 days'),
  ('00000000-0000-0000-0000-000000000901', 'Synthetic, too old', array[]::text[],
    now() - interval '400 days'),
  ('00000000-0000-0000-0000-000000000901', 'Synthetic, later', array[]::text[],
    now() + interval '400 days');
select results_eq(
  $$select question, created_at from public.question_history
    where question like 'Synthetic, %' order by created_at$$,
  $$values ('Synthetic, too old', now() - interval '60 days'),
    ('Synthetic, older', now() - interval '40 days'), ('Synthetic, later', now())$$,
  'a question keeps its own time, within the last 60 days');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000902';
select is_empty($$select 1 from public.question_history$$,
  'another citizen does not see the questions');
select throws_ok(
  $$select * from public.admin_get_searched_articles()$$, '42501', null,
  'a citizen cannot read the counts');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000905';
select results_eq(
  $$select * from public.admin_get_searched_articles()$$,
  $$values ('10', 5::bigint), ('14', 5::bigint)$$,
  'an article counts once for each question, and only the last 30 days');
select results_eq(
  $$select questions_asked, questions_this_week from public.admin_get_overview_counts()$$,
  $$values (8::bigint, 6::bigint)$$,
  'every question counts, in its own week');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
delete from public.question_history;
select is_empty($$select 1 from public.question_history$$,
  'the citizen deletes the history');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000905';
select is(
  (select questions_asked from public.admin_get_overview_counts()), 8::bigint,
  'the number of questions stays');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
select lives_ok(
  $$insert into public.question_history (id, citizen_id, question)
    values ('00000000-0000-0000-0000-0000000009f1',
      '00000000-0000-0000-0000-000000000901', 'Synthetic, sent again')$$,
  'the app chooses the id of a question');
select throws_ok(
  $$insert into public.question_history (id, citizen_id, question)
    values ('00000000-0000-0000-0000-0000000009f1',
      '00000000-0000-0000-0000-000000000901', 'Synthetic, sent again')$$,
  '23505', null, 'so a second try does not save it twice');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000902';
insert into public.question_history (citizen_id, question)
select '00000000-0000-0000-0000-000000000902', 'Synthetic question ' || n
from generate_series(1, 100) as n;
select throws_ok(
  $$insert into public.question_history (citizen_id, question)
    values ('00000000-0000-0000-0000-000000000902', 'Synthetic question 101')$$,
  'PT429', null, 'a hundred questions a day are enough');

-- Red flags ------------------------------------------------------------------

reset role;
set local request.jwt.claim.sub = '';
insert into public.reports (reporter_id, lawyer_id, reason) values
  ('00000000-0000-0000-0000-000000000901', '00000000-0000-0000-0000-000000000903', 'Synthetic'),
  ('00000000-0000-0000-0000-000000000901', '00000000-0000-0000-0000-000000000903', 'Synthetic'),
  ('00000000-0000-0000-0000-000000000902', '00000000-0000-0000-0000-000000000903', 'Synthetic');
insert into public.reports (
  reporter_id, lawyer_id, reason, status, resolution_reason, reviewed_by, reviewed_at
) values (
  '00000000-0000-0000-0000-000000000906', '00000000-0000-0000-0000-000000000903',
  'Synthetic', 'dismissed', 'Synthetic', '00000000-0000-0000-0000-000000000905', now()
);
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000905';
select is_empty($$select 1 from public.admin_get_flagged_lawyers()$$,
  'three reports of two people, and a dismissed one, are no flag');
reset role;
set local request.jwt.claim.sub = '';
insert into public.reports (reporter_id, lawyer_id, reason) values
  ('00000000-0000-0000-0000-000000000906', '00000000-0000-0000-0000-000000000903', 'Synthetic');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000905';
select results_eq(
  $$select * from public.admin_get_flagged_lawyers()$$,
  $$values ('00000000-0000-0000-0000-000000000903'::uuid, 3::bigint)$$,
  'reports of three people flag the lawyer');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000903';
select throws_ok(
  $$select * from public.admin_get_flagged_lawyers()$$, '42501', null,
  'a lawyer cannot ask for the flags');

-- The summary of the log -----------------------------------------------------

select throws_ok(
  $$select * from public.admin_get_log_summary()$$, '42501', null,
  'a lawyer cannot read the summary');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000905';
select lives_ok(
  $$select public.review_lawyer_application(
    '00000000-0000-0000-0000-000000000907', 'approve', null, 'SYNTHETIC-907')$$,
  'the application is approved');
select lives_ok(
  $$select public.admin_suspend_lawyer(
    '00000000-0000-0000-0000-000000000904', 'Synthetic reason')$$,
  'another lawyer is suspended');
reset role;
insert into app_private.audit_events (actor_id, action, target_type, target_id, occurred_at)
select '00000000-0000-0000-0000-000000000905', event.action, 'lawyer', 'synthetic',
  date_trunc(event.part, now() at time zone 'Asia/Karachi') at time zone 'Asia/Karachi'
    - interval '1 second'
from (values
  ('lawyer_application_approve', 'day'), ('lawyer_application_reject', 'day'),
  ('lawyer_suspended', 'week')
) as event (action, part);
set local role authenticated;
select results_eq(
  $$select * from public.admin_get_log_summary()$$,
  $$values (1::bigint, 2::bigint, 1::bigint)$$,
  'today and this week, in the time of Pakistan');

-- Helplines ------------------------------------------------------------------

set local role anon;
set local request.jwt.claim.sub = '';
select results_eq(
  $$select phone, note_en from public.helplines order by created_at$$,
  $$values ('1099', 'Free legal advice. Not open at night.'), ('15', null)$$,
  'a guest reads the two helplines of the guide');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
select throws_ok(
  $$select public.admin_save_helpline(null, 'Synthetic', 'Synthetic', '1234',
    'Synthetic', 'https://example.test/')$$,
  '42501', null, 'a citizen cannot add a helpline');
select throws_ok(
  $$select public.admin_remove_helpline((select id from public.helplines where phone = '15'))$$,
  '42501', null, 'nor remove one');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000905';
select throws_ok(
  format('select public.admin_save_helpline(null, %L, %L, %L, %L, %L, %L)',
    name, 'Synthetic', phone, 'Synthetic', source, note),
  '22023', null, 'not a helpline: ' || wrong)
from (values
  ('no name', ' ', '1234', 'https://example.test/', null),
  ('no number', 'Synthetic', 'call us', 'https://example.test/', null),
  ('no source', 'Synthetic', '1234', 'http://example.test/', null),
  ('a note in one language', 'Synthetic', '1234', 'https://example.test/', 'Synthetic')
) as helpline (wrong, name, phone, source, note);
do $$
begin
  perform set_config('haqsathi_test.helpline', public.admin_save_helpline(
    null, ' Synthetic line ', 'Synthetic', '0800-12345', 'Synthetic',
    'https://example.test/', 'Synthetic', 'Synthetic')::text, true);
end;
$$;
select lives_ok(
  $$select public.admin_save_helpline(current_setting('haqsathi_test.helpline')::uuid,
    'Synthetic line', 'Synthetic', '+92 51 1234567', 'Synthetic',
    'https://example.test/', '', '')$$,
  'an administrator adds one and changes it');
select results_eq(
  $$select phone, note_en, active and verified_at = now() from public.helplines
    where id = current_setting('haqsathi_test.helpline')::uuid$$,
  $$values ('+92 51 1234567', null::text, true)$$,
  'it has the new number, no note, and the time of the check');
select lives_ok(
  $$select public.admin_remove_helpline(current_setting('haqsathi_test.helpline')::uuid)$$,
  'and removes it');
select throws_ok(
  format('select public.%s', call), '55000', null, 'a removed helpline is not there: ' || call)
from unnest(array[
  $$admin_remove_helpline(current_setting('haqsathi_test.helpline')::uuid)$$,
  $$admin_save_helpline(current_setting('haqsathi_test.helpline')::uuid, 'Synthetic',
    'Synthetic', '1234', 'Synthetic', 'https://example.test/')$$
]) as call;
select results_eq(
  $$select action, reason from public.admin_get_audit_events()
    where target_type = 'helpline' order by action$$,
  $$values ('helpline_added', 'Synthetic line 0800-12345'),
    ('helpline_changed', 'Synthetic line +92 51 1234567'),
    ('helpline_removed', 'Synthetic line +92 51 1234567')$$,
  'the log has all three');

-- Reviews of articles --------------------------------------------------------

select throws_ok(
  format('select public.admin_save_article_review(%L, %L, %L, %L)', no, name, day, hash),
  '22023', null, 'not a review: ' || wrong)
from (values
  ('no article', '7', 'Synthetic Reviewer', '2026-12-01', repeat('a', 64)),
  ('no name', '10', ' ', '2026-12-01', repeat('a', 64)),
  ('no day', '10', 'Synthetic Reviewer', null, repeat('a', 64)),
  ('a day to come', '10', 'Synthetic Reviewer', '2999-01-01', repeat('a', 64)),
  ('no text', '10', 'Synthetic Reviewer', '2026-12-01', 'a')
) as review (wrong, no, name, day, hash);
select lives_ok(
  $$select public.admin_save_article_review('10', ' Synthetic Reviewer ', '2026-12-01',
    repeat('a', 64))$$,
  'an administrator records a review');
select lives_ok(
  $$select public.admin_save_article_review('10', 'Synthetic Reviewer', '2026-12-02',
    repeat('b', 64))$$,
  'and changes it');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
select throws_ok(
  $$select public.admin_save_article_review('10', 'Synthetic', '2026-12-01', repeat('a', 64))$$,
  '42501', null, 'a citizen cannot record a review');
select throws_ok(
  $$select public.admin_remove_article_review('10')$$,
  '42501', null, 'nor remove one');
set local role anon;
set local request.jwt.claim.sub = '';
select results_eq(
  $$select article_no, reviewer_name, reviewed_on, text_hash from public.article_reviews$$,
  $$values ('10', 'Synthetic Reviewer', '2026-12-02'::date, repeat('b', 64))$$,
  'a guest reads who reviewed what');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000905';
select lives_ok($$select public.admin_remove_article_review('10')$$,
  'an administrator removes a review');
select throws_ok($$select public.admin_remove_article_review('10')$$,
  '55000', null, 'only once');
select is(
  (select count(*)::integer from public.admin_get_audit_events()
   where target_type = 'article' and target_id = '10'),
  3, 'the log has all three');

-- Deleting an account --------------------------------------------------------

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000907';
select throws_ok($$select public.delete_my_account()$$, 'PT409', null,
  'the files go first');
delete from storage.objects;
select lives_ok($$select public.delete_my_account()$$, 'then the account can go');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000901';
select lives_ok($$select public.delete_my_account()$$, 'a citizen deletes the account');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000902';
select results_eq(
  $$select rating_count, rating_average from public.lawyer_public_profiles
    where user_id = '00000000-0000-0000-0000-000000000903'$$,
  $$values (1, 5.00::numeric)$$,
  'the rating went with the account');
reset role;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000903';
insert into storage.objects (bucket_id, name) values
  ('voice-notes', pg_temp.account(903) || '/synthetic');
insert into public.case_voice_notes (
  case_id, lawyer_user_id, object_path, seconds, visible_to_client
) values (
  current_setting('haqsathi_test.private_case')::uuid,
  '00000000-0000-0000-0000-000000000903', 'synthetic', 5, false
);
set local role authenticated;
select throws_ok($$select public.delete_my_account()$$, 'PT409', null,
  'the same for a lawyer with a voice note');
delete from storage.objects;
select lives_ok($$select public.delete_my_account()$$, 'a lawyer deletes the account');
reset role;
select is(
  (select count(*)::integer from public.case_voice_notes)
    + (select count(*)::integer from public.lawyer_ratings),
  0, 'no voice note and no rating of the lawyer stays');
insert into storage.objects (bucket_id, name) values
  ('bar-cards', pg_temp.account(905) || '/synthetic');
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000905';
select throws_ok($$select public.delete_my_account()$$, '55000', null,
  'the only administrator is not asked for the files first');

select * from finish();
rollback;
