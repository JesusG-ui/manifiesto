-- Bucket de Storage para fotos de evidencia + políticas TEMPORALES de desarrollo.
-- INSEGURO para producción (acceso abierto): reemplazar cuando haya autenticación real.
-- Correr una sola vez, después de schema.sql y schema_dev_policies.sql.

insert into storage.buckets (id, name, public)
values ('evidencias', 'evidencias', true)
on conflict (id) do nothing;

create policy "dev: subir evidencias"
on storage.objects for insert
to anon
with check (bucket_id = 'evidencias');

create policy "dev: leer evidencias"
on storage.objects for select
to anon
using (bucket_id = 'evidencias');

create policy "dev: borrar evidencias"
on storage.objects for delete
to anon
using (bucket_id = 'evidencias');
