-- CLÍNICA ILERNA · Catálogo común de tratamientos y compañías
-- Supabase → SQL Editor → New query → Run (una sola vez)
-- No borra ni modifica pacientes, facturas, presupuestos o cuentas.
create table if not exists public.clinic_catalog (
  id integer primary key check (id = 1),
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id)
);
alter table public.clinic_catalog enable row level security;

drop policy if exists "ilerna_catalog_read" on public.clinic_catalog;
create policy "ilerna_catalog_read" on public.clinic_catalog
for select to authenticated using (true);

drop policy if exists "ilerna_catalog_insert" on public.clinic_catalog;
create policy "ilerna_catalog_insert" on public.clinic_catalog
for insert to authenticated with check (
  id=1 and updated_by=(select auth.uid())
  and exists (
    select 1 from public.profiles p
    where p.id=(select auth.uid()) and p.role='profesor' and p.active is true
  )
);

drop policy if exists "ilerna_catalog_update" on public.clinic_catalog;
create policy "ilerna_catalog_update" on public.clinic_catalog
for update to authenticated using (
  exists (
    select 1 from public.profiles p
    where p.id=(select auth.uid()) and p.role='profesor' and p.active is true
  )
) with check (
  id=1 and updated_by=(select auth.uid())
  and exists (
    select 1 from public.profiles p
    where p.id=(select auth.uid()) and p.role='profesor' and p.active is true
  )
);

drop policy if exists "ilerna_catalog_delete" on public.clinic_catalog;
revoke all on public.clinic_catalog from anon;
grant select,insert,update on public.clinic_catalog to authenticated;
