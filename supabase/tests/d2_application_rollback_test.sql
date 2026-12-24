\set ON_ERROR_STOP on
-- Isolated development database only. No commits, provider changes, or real users.
begin;
set local statement_timeout = '30s';
set local lock_timeout = '5s';
set local search_path = public, extensions;

do $$
begin
  if exists (select 1 from auth.users where id in (
    'd2000000-0000-4000-8000-000000000001',
    'd2000000-0000-4000-8000-000000000002',
    'd2000000-0000-4000-8000-000000000003'
  ) or email in ('d2-applicant@haqsathi.test', 'd2-citizen@haqsathi.test',
                 'd2-admin@haqsathi.test')) then
    raise exception 'Synthetic identity collision';
  end if;
  if exists (select 1 from app_private.lawyer_credentials
    where lower(btrim(bar_council)) = 'd2 synthetic bar'
      and lower(btrim(submitted_license)) in ('d2-synthetic-one', 'd2-synthetic-corrected')) then
    raise exception 'Synthetic credential collision';
  end if;
end $$;

select no_plan();
insert into auth.users (id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values
 ('d2000000-0000-4000-8000-000000000001','00000000-0000-0000-0000-000000000000','authenticated','authenticated','d2-applicant@haqsathi.test','',now(),'{}','{}',now(),now()),
 ('d2000000-0000-4000-8000-000000000002','00000000-0000-0000-0000-000000000000','authenticated','authenticated','d2-citizen@haqsathi.test','',now(),'{}','{}',now(),now()),
 ('d2000000-0000-4000-8000-000000000003','00000000-0000-0000-0000-000000000000','authenticated','authenticated','d2-admin@haqsathi.test','',now(),'{}','{}',now(),now());

select is((select count(*)::integer from app_private.account_roles where user_id in
 ('d2000000-0000-4000-8000-000000000001','d2000000-0000-4000-8000-000000000002','d2000000-0000-4000-8000-000000000003') and role='citizen'), 3, 'bootstrap assigns three citizen roles');
update app_private.account_roles set role='admin'
where user_id='d2000000-0000-4000-8000-000000000003' and role='citizen';
select is((select count(*)::integer from app_private.account_roles where user_id='d2000000-0000-4000-8000-000000000003' and role='admin'), 1, 'operator bootstraps only synthetic administrator');

set local role authenticated;
set local request.jwt.claim.sub='d2000000-0000-4000-8000-000000000001';
select throws_ok($$select public.submit_lawyer_application('Synthetic applicant','D2-SYNTHETIC-ONE','D2 SYNTHETIC BAR')$$,'42501',null,'submission requires current consent');
select lives_ok($$select public.record_consent_acceptance((select required_consent_version from public.get_my_account_status()))$$,'applicant accepts current consent');
select lives_ok($$select public.submit_lawyer_application('Synthetic applicant','D2-SYNTHETIC-ONE','D2 SYNTHETIC BAR')$$,'applicant submits');
select is((select status from public.get_my_lawyer_application()),'pending','submission is pending');
select is((select account_role_text from public.get_my_account_status()),'citizen','pending applicant remains citizen');
select throws_ok($$select public.submit_lawyer_application('Synthetic applicant','D2-SYNTHETIC-ONE','D2 SYNTHETIC BAR')$$,'23505',null,'duplicate submission denied');
select throws_ok($$update app_private.account_roles set role='admin' where user_id='d2000000-0000-4000-8000-000000000001'$$,'42501',null,'applicant cannot self-promote');
select throws_ok($$select public.review_lawyer_application('d2000000-0000-4000-8000-000000000001','approve',null,'D2-SYNTHETIC-ONE')$$,'42501',null,'applicant cannot approve');
select is((select count(*)::integer from public.lawyer_public_profiles where user_id='d2000000-0000-4000-8000-000000000001' and is_listed),0,'pending profile is not listed');

set local request.jwt.claim.sub='d2000000-0000-4000-8000-000000000002';
select lives_ok($$select public.record_consent_acceptance((select required_consent_version from public.get_my_account_status()))$$,'unrelated citizen accepts consent');
select is((select count(*)::integer from public.profiles where user_id='d2000000-0000-4000-8000-000000000001'),0,'unrelated citizen cannot read applicant profile');
with changed as (
  update public.profiles set display_name='Synthetic unauthorized change'
  where user_id='d2000000-0000-4000-8000-000000000001' returning 1
)
select is((select count(*)::integer from changed),0,'unrelated citizen cannot edit applicant profile');
select is((select count(*)::integer from public.get_my_lawyer_application()),0,'unrelated citizen does not see applicant credentials');
select is((select count(*)::integer from public.lawyer_public_profiles where user_id='d2000000-0000-4000-8000-000000000001'),0,'unrelated citizen cannot discover pending profile');
select throws_ok($$select * from app_private.lawyer_credentials$$,'42501',null,'unrelated citizen cannot read private credentials');
select throws_ok($$select * from app_private.user_contacts$$,'42501',null,'unrelated citizen cannot read private contacts');
select throws_ok($$select public.review_lawyer_application('d2000000-0000-4000-8000-000000000001','reject','Synthetic reason',null)$$,'42501',null,'unrelated citizen cannot review');

set local request.jwt.claim.sub='d2000000-0000-4000-8000-000000000003';
select lives_ok($$select public.record_consent_acceptance((select required_consent_version from public.get_my_account_status()))$$,'administrator accepts consent');
select lives_ok($$select public.review_lawyer_application('d2000000-0000-4000-8000-000000000001','reject','Synthetic correction required',null)$$,'administrator rejects');
set local request.jwt.claim.sub='d2000000-0000-4000-8000-000000000001';
select is((select status from public.get_my_lawyer_application()),'rejected','applicant sees rejection');
select is((select rejection_reason from public.get_my_lawyer_application()),'Synthetic correction required','applicant sees reason');
select is((select account_role_text from public.get_my_account_status()),'citizen','rejected applicant remains citizen');
select lives_ok($$update public.profiles set display_name='Synthetic corrected' where user_id='d2000000-0000-4000-8000-000000000001'$$,'rejected applicant corrects profile');
select lives_ok($$select public.submit_lawyer_application('Synthetic corrected','D2-SYNTHETIC-CORRECTED','D2 SYNTHETIC BAR')$$,'applicant corrects credential and resubmits');
select is((select status from public.get_my_lawyer_application()),'pending','resubmission is pending');
select is((select rejection_reason from public.get_my_lawyer_application()),null::text,'resubmission clears old reason');
select is((select submitted_license from public.get_my_lawyer_application()),'D2-SYNTHETIC-CORRECTED','corrected credential persisted in transaction');
set local request.jwt.claim.sub='d2000000-0000-4000-8000-000000000003';
select throws_ok($$select public.review_lawyer_application('d2000000-0000-4000-8000-000000000001','approve',null,'D2-WRONG')$$,'22023',null,'mismatched approval denied');
select lives_ok($$select public.review_lawyer_application('d2000000-0000-4000-8000-000000000001','approve',null,'D2-SYNTHETIC-CORRECTED')$$,'administrator approves corrected credential');
set local request.jwt.claim.sub='d2000000-0000-4000-8000-000000000001';
select is((select account_role_text from public.get_my_account_status()),'lawyer','approval assigns lawyer role');
select is((select status from public.get_my_lawyer_application()),'verified','approval verifies application');
select is((select count(*)::integer from public.notifications where recipient_id='d2000000-0000-4000-8000-000000000001' and kind='lawyer_application_decided'),2,'two decisions create two notifications');
reset role;
select is((select count(*)::integer from app_private.audit_events where actor_id='d2000000-0000-4000-8000-000000000003' and target_id='d2000000-0000-4000-8000-000000000001' and action in ('lawyer_application_reject','lawyer_application_approve')),2,'two decisions create two audit events');
select * from finish();
rollback;
