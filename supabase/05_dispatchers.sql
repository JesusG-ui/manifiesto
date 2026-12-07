-- Despachadores con login real (Supabase Auth) en vez del selector abierto.
-- Cada despachador es un usuario de auth.users; esta tabla solo guarda el
-- nombre de usuario visible y sirve para que las políticas RLS puedan
-- comprobar "¿la persona que llama es un despachador?" (exists (...)).
-- Coincide con la referencia a `dispatchers` que ya estaba prevista en schema.sql.

create table if not exists dispatchers (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  username text not null unique,
  created_at timestamptz not null default now()
);

alter table dispatchers enable row level security;

-- Un despachador ya logueado puede ver la lista de despachadores (para
-- gestionar altas/bajas desde el panel). Crear y borrar despachadores pasa
-- por una ruta de servidor con la service_role key, que ignora RLS.
create policy "despachadores pueden ver la lista de despachadores"
on dispatchers for select
using (exists (select 1 from dispatchers d where d.user_id = auth.uid()));
