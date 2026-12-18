-- =====================================================================
--  App "Paradas de máquina" (WECO · PONY) — configuración de Supabase
--  Pegar completo en Supabase → SQL Editor → New query → Run.
--  Se puede ejecutar más de una vez sin dañar los datos.
-- =====================================================================

-- 1) Reportes: un registro por máquina + fecha + turno (ej. WECO_2026-12-15_N).
--    "doc" guarda el reporte completo, con sus paradas.
create table if not exists public.reportes (
  id          text primary key
              check (id ~ '^(WECO|PONY)_\d{4}-\d{2}-\d{2}_[DN]$'),
  doc         jsonb not null default '{}'::jsonb,
  creado_en   timestamptz not null default now(),
  actualizado timestamptz not null default now()
);

-- 2) Catálogos: tipos de parada y operadores (una sola fila, id = 'main').
create table if not exists public.catalogos (
  id    text primary key default 'main' check (id = 'main'),
  tipos jsonb not null default '[]'::jsonb,
  ops   jsonb not null default '[]'::jsonb,
  actualizado timestamptz not null default now()
);

-- 3) Guardar un reporte sin perder paradas: une las paradas por su id
--    en el servidor, para que dos equipos que guardan a la vez no se pisen.
create or replace function public.guardar_reporte(p_id text, p_base jsonb, p_campos jsonb)
returns jsonb
language plpgsql
set search_path = public
as $$
declare
  actual jsonb;
  nuevo  jsonb;
begin
  if p_id !~ '^(WECO|PONY)_\d{4}-\d{2}-\d{2}_[DN]$' then
    raise exception 'id de reporte inválido: %', p_id;
  end if;
  if octet_length(coalesce(p_campos, '{}'::jsonb)::text) > 200000 then
    raise exception 'reporte demasiado grande';
  end if;

  select doc into actual from public.reportes where id = p_id for update;
  actual := coalesce(actual, coalesce(p_base, '{}'::jsonb));

  nuevo := actual || (coalesce(p_campos, '{}'::jsonb) - 'paradas');
  nuevo := jsonb_set(nuevo, '{paradas}',
             coalesce(actual -> 'paradas', '{}'::jsonb) || coalesce(p_campos -> 'paradas', '{}'::jsonb));
  nuevo := nuevo || jsonb_build_object(
             'maq',   split_part(p_id, '_', 1),
             'fecha', split_part(p_id, '_', 2),
             'turno', split_part(p_id, '_', 3),
             'act',   to_char(now() at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'));

  insert into public.reportes (id, doc, actualizado)
  values (p_id, nuevo, now())
  on conflict (id) do update set doc = excluded.doc, actualizado = now();

  return nuevo;
end;
$$;

-- 4) Seguridad (RLS): la app usa la clave pública, así que se habilita
--    explícitamente solo lo que la app necesita.
alter table public.reportes  enable row level security;
alter table public.catalogos enable row level security;

drop policy if exists "app lee reportes"      on public.reportes;
drop policy if exists "app crea reportes"     on public.reportes;
drop policy if exists "app edita reportes"    on public.reportes;
drop policy if exists "app borra reportes"    on public.reportes;
drop policy if exists "app lee catalogos"     on public.catalogos;
drop policy if exists "app guarda catalogos"  on public.catalogos;
drop policy if exists "app edita catalogos"   on public.catalogos;

create policy "app lee reportes"     on public.reportes  for select using (true);
create policy "app crea reportes"    on public.reportes  for insert with check (true);
create policy "app edita reportes"   on public.reportes  for update using (true) with check (true);
create policy "app borra reportes"   on public.reportes  for delete using (true);
create policy "app lee catalogos"    on public.catalogos for select using (true);
create policy "app guarda catalogos" on public.catalogos for insert with check (true);
create policy "app edita catalogos"  on public.catalogos for update using (true) with check (true);

grant select, insert, update, delete on public.reportes  to anon, authenticated;
grant select, insert, update         on public.catalogos to anon, authenticated;
grant execute on function public.guardar_reporte(text, jsonb, jsonb) to anon, authenticated;

-- Listo. Debe aparecer "Success. No rows returned".
