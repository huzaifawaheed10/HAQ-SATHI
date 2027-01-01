-- The six discovery categories approved in FR-30. Without them a lawyer cannot
-- choose a practice area. Urdu labels need review before bilingual release.
insert into public.practice_areas (name_en, name_ur) values
  ('Property', 'جائیداد'),
  ('Criminal', 'فوجداری'),
  ('Family', 'خاندانی'),
  ('Labour', 'مزدور'),
  ('Rights', 'حقوق'),
  ('Tax', 'ٹیکس')
on conflict (name_en) do nothing;
