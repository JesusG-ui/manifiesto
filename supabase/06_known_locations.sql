-- Memoria de ubicaciones confirmadas por los repartidores. Cada vez que alguien
-- corrige la ubicación de un paquete parado en la dirección real, guardamos esa
-- coincidencia (dirección normalizada -> lat/lon). La próxima vez que se cree o
-- geocodifique un paquete con la misma dirección, se usa este dato en vez de
-- pedirle (otra vez) a un proveedor externo que adivine — así el sistema se
-- pone más preciso con el uso, en vez de repetir siempre los mismos errores.

create table if not exists known_locations (
  id uuid primary key default gen_random_uuid(),
  address_key text not null unique,   -- dirección normalizada (sin tildes/mayúsculas/espacios de más)
  address_label text not null,        -- dirección tal cual se guardó, para mostrarla bonita
  lat double precision not null,
  lon double precision not null,
  updated_at timestamptz not null default now()
);

alter table known_locations enable row level security;

-- Igual que drivers/packages/evidence: acceso abierto con la anon key mientras
-- no exista una sesión real para repartidores (ver docs/arquitectura.md → Seguridad).
create policy "dev: acceso total a known_locations"
on known_locations for all
using (true) with check (true);
