-- ============================================================
-- DigettNotes+ — Comentarios y votos (likes / dislikes)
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
  where slug = p_slug
    and p_slug ~ '^(articulos|relatos)/[a-z0-9-]+$'
    and char_length(p_slug) between 1 and 200;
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
  if p_slug is null
    or char_length(p_slug) not between 1 and 200
    or p_slug !~ '^(articulos|relatos)/[a-z0-9-]+$' then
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

-- Cualquiera puede leer los comentarios publicados.
drop policy if exists "leer comentarios aprobados" on public.comentarios;
drop policy if exists "leer comentarios publicos" on public.comentarios;
create policy "leer comentarios publicos"
  on public.comentarios
  for select
  to anon, authenticated
  using (aprobado = true);

-- El insert directo desde el cliente se deshabilita: la inserción pasa por la
-- función `comentar(...)`, que valida y sanea los datos.
drop policy if exists "insertar comentarios pendientes" on public.comentarios;
drop policy if exists "insertar comentarios" on public.comentarios;
revoke insert on table public.comentarios from anon, authenticated;
grant select on table public.comentarios to anon, authenticated;

-- ------------------------------------------------------------
-- 5. Publicar un comentario (validado y saneado en servidor)
-- ------------------------------------------------------------
create or replace function public.comentar(
  p_slug text,
  p_nombre text,
  p_cuerpo text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_nombre text;
  v_cuerpo text;
  v_recientes integer;
begin
  if p_slug is null
    or char_length(p_slug) not between 1 and 200
    or p_slug !~ '^(articulos|relatos)/[a-z0-9-]+$' then
    raise exception 'slug inválido';
  end if;

  -- Sanea: quita caracteres de control (excepto salto de línea/tab en cuerpo),
  -- recorta y colapsa espacios.
  v_nombre := regexp_replace(coalesce(p_nombre, ''), '[\x00-\x1F\x7F]', '', 'g');
  v_nombre := regexp_replace(trim(v_nombre), '\s+', ' ', 'g');

  v_cuerpo := regexp_replace(coalesce(p_cuerpo, ''), '[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]', '', 'g');
  v_cuerpo := trim(v_cuerpo);

  if char_length(v_nombre) < 1 or char_length(v_nombre) > 40 then
    raise exception 'nombre inválido';
  end if;

  if char_length(v_cuerpo) < 1 or char_length(v_cuerpo) > 2000 then
    raise exception 'comentario inválido';
  end if;

  -- Anti-flood básico por slug (defensa en profundidad; no reemplaza rate-limit en edge/gateway).
  select count(*) into v_recientes
  from public.comentarios
  where slug = p_slug
    and created_at > now() - interval '2 minutes';

  if v_recientes >= 5 then
    raise exception 'demasiados comentarios, intenta más tarde';
  end if;

  insert into public.comentarios (slug, nombre, cuerpo, aprobado)
  values (p_slug, v_nombre, v_cuerpo, true);
end;
$$;

grant execute on function public.comentar(text, text, text) to anon, authenticated;

-- ------------------------------------------------------------
-- 6. Moderación (opcional)
--
-- Los comentarios se publican al instante (aprobado = true) tras pasar la
-- validación de `comentar(...)`. Desde el SQL Editor podés revisarlos o borrarlos:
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
--   1) cambia `aprobado` por defecto a false y ajusta `comentar(...)` para insertar false;
--   2) la política de lectura ya filtra por `aprobado = true`.
-- ------------------------------------------------------------
