-- Guarda el orden de ruta que arma cada repartidor, para que sobreviva
-- recargas de página. Correr una sola vez en el SQL Editor de Supabase.

alter table packages add column if not exists route_position integer;
create index if not exists idx_packages_route_position on packages (route_position);
