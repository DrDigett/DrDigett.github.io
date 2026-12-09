-- ============================================================
-- DigettNotes+ · Comentarios y votos (likes / dislikes)
-- Ejecutar completo en el SQL Editor de Supabase.
-- Es idempotente: se puede volver a ejecutar sin romper nada.
-- ============================================================

-- ------------------------------------------------------------
-- 1. Tabla de votos
-- ------------------------------------------------------------
create table if not exists public.votos (
  id bigint generated always as identity primary key,
  slug text not null,
  tipo smallint not null check (tipo in (1, -1)), -- 1 = like, -1 = dislike
  visitor uuid not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (slug, visitor) -- un voto por visitante y texto
);

alter table public.votos enable row level security;

-- Sin políticas: nadie accede a esta tabla directamente.
-- Solo las funciones SECURITY DEFINER de abajo pueden leerla/escribirla.
revoke all on table public.votos from anon, authenticated;

-- ------------------------------------------------------------
-- 2. Leer el estado de votos de un texto
-- ------------------------------------------------------------
create or replace function public.votos_leer(p_slug text, p_visitor uuid)
returns table (likes bigint, dislikes bigint, mi_voto smallint)
language sql
security definer
set search_path = public
as $$
  select
    count(*) filter (where tipo = 1),
    count(*) filter (where tipo = -1),
    coalesce(max(tipo) filter (where visitor = p_visitor), 0)::smallint
  from public.votos
  where slug = p_slug;
$$;

-- ------------------------------------------------------------
-- 3. Votar (p_tipo = 1 like, -1 dislike, 0 quitar voto)
-- ------------------------------------------------------------
create or replace function public.votar(
  p_slug text,
  p_tipo smallint,
  p_visitor uuid
)
returns table (likes bigint, dislikes bigint, mi_voto smallint)
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_slug is null or char_length(p_slug) not between 1 and 200 then
    raise exception 'slug inválido';
  end if;

  if p_visitor is null then
    raise exception 'visitante inválido';
  end if;

  if p_tipo is null or p_tipo not in (1, -1, 0) then
    raise exception 'voto inválido';
  end if;

  if p_tipo = 0 then
    delete from public.votos where slug = p_slug and visitor = p_visitor;
  else
    insert into public.votos (slug, tipo, visitor)
    values (p_slug, p_tipo, p_visitor)
    on conflict (slug, visitor)
    do update set tipo = excluded.tipo, updated_at = now();
  end if;

  return query select * from public.votos_leer(p_slug, p_visitor);
end;
$$;

grant execute on function public.votos_leer(text, uuid) to anon, authenticated;
grant execute on function public.votar(text, smallint, uuid) to anon, authenticated;

-- ------------------------------------------------------------
-- 4. Tabla de comentarios
-- ------------------------------------------------------------
create table if not exists public.comentarios (
  id bigint generated always as identity primary key,
  slug text not null check (char_length(slug) between 1 and 200),
  nombre text not null check (char_length(nombre) between 1 and 40),
  cuerpo text not null check (char_length(cuerpo) between 1 and 2000),
  aprobado boolean not null default true,
  created_at timestamptz not null default now()
);

-- Migración: si ya existía la tabla con moderación previa, pasa a publicación
-- inmediata. (Los comentarios ya guardados se vuelven visibles.)
alter table public.comentarios alter column aprobado set default true;

create index if not exists comentarios_slug_fecha_idx
  on public.comentarios (slug, created_at desc);

alter table public.comentarios enable row level security;

-- Cualquiera puede leer todos los comentarios publicados.
drop policy if exists "leer comentarios aprobados" on public.comentarios;
drop policy if exists "leer comentarios publicos" on public.comentarios;
create policy "leer comentarios publicos"
  on public.comentarios
  for select
  to anon, authenticated
  using (true);

-- Cualquiera puede publicar; el comentario se ve al instante.
drop policy if exists "insertar comentarios pendientes" on public.comentarios;
drop policy if exists "insertar comentarios" on public.comentarios;
create policy "insertar comentarios"
  on public.comentarios
  for insert
  to anon, authenticated
  with check (true);

-- No se permite update ni delete desde el cliente.
grant select, insert on table public.comentarios to anon, authenticated;
grant usage, select on sequence public.comentarios_id_seq to anon, authenticated;

-- ------------------------------------------------------------
-- 5. Moderación (opcional)
--
-- Por defecto los comentarios se publican al instante (aprobado = true).
-- Desde el SQL Editor podés revisarlos o borrarlos:
--
--   -- ver últimos comentarios
--   select id, slug, nombre, cuerpo, created_at
--   from public.comentarios
--   order by created_at desc;
--
--   -- borrar uno
--   delete from public.comentarios where id = 123;
--
-- Si más adelante querés volver a moderar antes de publicar:
--
--   alter table public.comentarios alter column aprobado set default false;
--   drop policy if exists "leer comentarios publicos" on public.comentarios;
--   create policy "leer comentarios aprobados"
--     on public.comentarios for select to anon, authenticated
--     using (aprobado = true);
--   drop policy if exists "insertar comentarios" on public.comentarios;
--   create policy "insertar comentarios pendientes"
--     on public.comentarios for insert to anon, authenticated
--     with check (aprobado = false);
-- ------------------------------------------------------------
