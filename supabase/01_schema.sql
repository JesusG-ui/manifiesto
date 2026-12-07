-- Esquema de base de datos — Manifiesto de Reparto
-- Fuente de verdad única para manifiesto-web y manifiesto-app.
-- Ejecutar en Supabase: Project → SQL Editor.

create extension if not exists "pgcrypto";

create type package_status as enum (
  'pendiente', 'asignado', 'en_camino', 'entregado', 'incidencia'
);

create table drivers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  phone text,
  pin_hash text not null,       -- nunca guardes el PIN en texto plano, ver sección de seguridad del manifiesto
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table packages (
  id uuid primary key default gen_random_uuid(),
  tracking_code text,
  recipient text not null,
  phone text,
  address text not null,
  notes text,
  lat double precision,
  lon double precision,
  driver_id uuid references drivers(id) on delete set null,
  status package_status not null default 'pendiente',
  incident_note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_packages_tracking_code on packages (tracking_code);
create index idx_packages_status on packages (status);
create index idx_packages_driver on packages (driver_id);

create table evidence (
  id uuid primary key default gen_random_uuid(),
  package_id uuid not null references packages(id) on delete cascade,
  photo_url text,              -- ruta dentro del bucket de Supabase Storage
  note text,
  lat double precision,
  lon double precision,
  created_at timestamptz not null default now()
);

create index idx_evidence_package on evidence (package_id);

-- Trigger para que updated_at se actualice solo

create or replace function set_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger trg_packages_updated_at
before update on packages
for each row execute function set_updated_at();

-- Row Level Security (activar y ajustar políticas antes de ir a producción)
-- NOTA: esta política queda pendiente hasta crear la tabla `dispatchers`
-- y definir cómo se autentica un despachador (Supabase Auth). Sin eso,
-- "create policy" falla porque `dispatchers` todavía no existe.

alter table packages enable row level security;

-- create policy "repartidor ve solo lo suyo"
-- on packages for select
-- using (driver_id = auth.uid() or exists (
--   select 1 from dispatchers d where d.user_id = auth.uid()
-- ));
