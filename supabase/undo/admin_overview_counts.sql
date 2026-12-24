-- Takes admin_overview_counts.sql out again. It only reads, so no data is lost.
-- Admin Overview then says that these figures are not connected.
--
-- Afterwards mark it as undone, so that the next `supabase db push` applies it
-- again: supabase migration repair --status reverted <version>
drop function public.admin_get_overview_counts();
