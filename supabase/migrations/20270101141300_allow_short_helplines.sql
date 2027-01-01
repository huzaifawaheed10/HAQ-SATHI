-- Pakistani short codes such as 15 have two digits; the original rule required
-- three characters. Only the minimum length changes.
alter table public.helplines
  drop constraint helplines_phone_length,
  add constraint helplines_phone_length check (char_length(btrim(phone)) between 2 and 40);

create or replace function public.admin_save_helpline(
  p_helpline_id uuid,
  p_name_en text,
  p_name_ur text,
  p_phone text,
  p_jurisdiction text,
  p_source_url text,
  p_verified boolean,
  p_active boolean
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := app_private.require_admin();
  v_helpline_id uuid := p_helpline_id;
begin
  if char_length(btrim(coalesce(p_name_en, ''))) not between 1 and 160
     or char_length(btrim(coalesce(p_name_ur, ''))) not between 1 and 160
     or btrim(coalesce(p_phone, '')) !~ '^[+]?[0-9][0-9 -]{0,30}[0-9]$'
     or char_length(btrim(coalesce(p_jurisdiction, ''))) not between 1 and 160
     or btrim(coalesce(p_source_url, '')) !~ '^https?://[^[:space:]]+$'
     or p_verified is null or p_active is null
     or (p_active and not p_verified) then
    raise exception using errcode = '22023', message = 'Invalid helpline, or active without verification';
  end if;

  if v_helpline_id is null then
    insert into public.helplines (
      name_en, name_ur, phone, jurisdiction, source_url, verified_at, active
    ) values (
      btrim(p_name_en), btrim(p_name_ur), btrim(p_phone), btrim(p_jurisdiction),
      btrim(p_source_url), case when p_verified then now() end, p_active
    ) returning id into v_helpline_id;
  else
    update public.helplines
    set name_en = btrim(p_name_en), name_ur = btrim(p_name_ur), phone = btrim(p_phone),
        jurisdiction = btrim(p_jurisdiction), source_url = btrim(p_source_url),
        verified_at = case when p_verified then now() end, active = p_active
    where id = v_helpline_id;
    if not found then
      raise exception using errcode = '55000', message = 'Helpline not found';
    end if;
  end if;

  insert into app_private.audit_events (actor_id, action, target_type, target_id)
  values (v_actor_id, case when p_helpline_id is null then 'helpline_added' else 'helpline_updated' end,
    'helpline', v_helpline_id::text);
  return v_helpline_id;
end;
$$;
