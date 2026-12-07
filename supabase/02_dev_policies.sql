-- Políticas TEMPORALES de desarrollo — acceso abierto con la anon key.
-- INSEGURO para producción: reemplazar por políticas reales cuando se
-- conecte Supabase Auth (despachadores) y la sesión de repartidor por PIN.
-- Ver docs/arquitectura.md → sección "Seguridad".

alter table drivers enable row level security;
alter table evidence enable row level security;
-- packages ya quedó con RLS activado al correr schema.sql

create policy "dev: acceso total a drivers"
on drivers for all
using (true) with check (true);

create policy "dev: acceso total a packages"
on packages for all
using (true) with check (true);

create policy "dev: acceso total a evidence"
on evidence for all
using (true) with check (true);
