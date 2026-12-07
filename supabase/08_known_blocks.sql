-- Referencias de manzana/urbanización, curadas a mano (ej. desde capturas de
-- Geodir Maps) para mejorar el geocodificador automático en zonas donde Google
-- no tiene el dato exacto. A diferencia de known_locations (que guarda la
-- dirección EXACTA de un paquete ya confirmado), esto guarda un punto de
-- referencia para un bloque completo (una urbanización, una manzana), así que
-- ayuda incluso a direcciones que la app nunca ha visto antes, mientras
-- mencionen ese mismo lugar.

create table if not exists known_blocks (
  id uuid primary key default gen_random_uuid(),
  label text not null,        -- texto legible, ej. "Urb. Santa Rosa, Manzana C"
  search_text text not null,  -- mismo texto, usado para machear contra direcciones nuevas
  lat double precision not null,
  lon double precision not null,
  created_at timestamptz not null default now()
);

alter table known_blocks enable row level security;

-- Política "dev": el repartidor/despachador no tienen sesión real de Supabase
-- Auth (solo PIN validado en el cliente), así que se deja abierta como el
-- resto de tablas operativas (drivers, packages, known_locations).
create policy "dev acceso total known_blocks"
on known_blocks for all
using (true) with check (true);
