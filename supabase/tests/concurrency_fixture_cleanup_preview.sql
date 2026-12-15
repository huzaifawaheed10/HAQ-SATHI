-- Read-only cleanup scope preview. This file never deletes data.
\set ON_ERROR_STOP on
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
\ir concurrency_fixture_scope_guard.sql
\ir concurrency_cleanup_exact_guard.sql

SELECT table_name, row_count
FROM (VALUES
  ('auth.users', (SELECT count(*)::bigint FROM auth.users)),
  ('public.profiles', (SELECT count(*)::bigint FROM public.profiles)),
  ('public.consent_acceptances', (SELECT count(*)::bigint FROM public.consent_acceptances)),
  ('app_private.account_roles', (SELECT count(*)::bigint FROM app_private.account_roles)),
  ('app_private.user_contacts', (SELECT count(*)::bigint FROM app_private.user_contacts)),
  ('public.lawyer_public_profiles', (SELECT count(*)::bigint FROM public.lawyer_public_profiles)),
  ('app_private.lawyer_credentials', (SELECT count(*)::bigint FROM app_private.lawyer_credentials)),
  ('public.consultation_requests', (SELECT count(*)::bigint FROM public.consultation_requests)),
  ('public.request_articles', (SELECT count(*)::bigint FROM public.request_articles)),
  ('app_private.cases', (SELECT count(*)::bigint FROM app_private.cases)),
  ('app_private.case_private', (SELECT count(*)::bigint FROM app_private.case_private)),
  ('public.case_shares', (SELECT count(*)::bigint FROM public.case_shares)),
  ('public.case_updates', (SELECT count(*)::bigint FROM public.case_updates)),
  ('public.notifications', (SELECT count(*)::bigint FROM public.notifications)),
  ('app_private.audit_events', (SELECT count(*)::bigint FROM app_private.audit_events))
) AS counts(table_name, row_count)
ORDER BY table_name;

ROLLBACK;
