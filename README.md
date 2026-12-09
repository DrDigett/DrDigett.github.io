# DrDigett.github.io
DigettNotes+ mi primer proyecto mediano hecho con ustedes y para ustedes

## Comentarios y votos (Supabase)

Los artículos y relatos incluyen una sección de **likes/dislikes y comentarios**
respaldada por [Supabase](https://supabase.com). El sitio sigue siendo estático:
el navegador llama a la API REST de Supabase con la clave pública (`anon`), y la
seguridad vive en las políticas **RLS** de la base.

### 1. Crear el proyecto y el esquema

1. Crea un proyecto en [supabase.com/dashboard](https://supabase.com/dashboard).
2. Abre **SQL Editor**, pega el contenido de [`supabase/schema.sql`](supabase/schema.sql)
   y ejecútalo. Crea las tablas `votos` y `comentarios`, sus políticas RLS y las
   funciones RPC `votar` / `votos_leer`.
3. En **Project Settings → API** copia la `Project URL` y la `anon public key`.

### 2. Configurar las claves

En local, copia `.env.example` a `.env` y rellena los valores:

```env
PUBLIC_SUPABASE_URL=https://tu-proyecto.supabase.co
PUBLIC_SUPABASE_ANON_KEY=tu-anon-key
```

En GitHub (para el despliegue), ve a **Settings → Secrets and variables → Actions
→ Variables** y crea las mismas dos variables. El workflow [`deploy.yml`](.github/workflows/deploy.yml)
las inyecta en el build.

> Si faltan las claves, la sección de comentarios no se renderiza y el resto del
> sitio funciona igual.

### 3. Comentarios públicos

Los comentarios se publican **al instante** (`aprobado = true`) y se ven en la
página del artículo. Podés revisarlos o borrarlos desde el SQL Editor:

```sql
-- ver últimos comentarios
select id, slug, nombre, cuerpo, created_at
from public.comentarios
order by created_at desc;

-- borrar uno
delete from public.comentarios where id = 123;
```

Si preferís moderar antes de publicar, `supabase/schema.sql` incluye al final las
sentencias para volver a `aprobado = false`.

### Notas

- Los votos se guardan con un identificador anónimo en `localStorage`; se puede
  reiniciar borrando datos del navegador (aceptable para un blog personal).
- El plan gratuito de Supabase **pausa el proyecto tras ~7 días sin actividad**.
  El primer acceso tras una pausa puede tardar unos segundos; se puede reactivar
  desde el panel o mantener despierto con un cron de GitHub Actions.
- La CSP de `BaseLayout.astro` permite `connect-src https://*.supabase.co`. Si
  usas un dominio propio para Supabase, añádelo ahí.
 
