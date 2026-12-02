-- CLÍNICA ILERNA · Calificaciones compartidas con publicación controlada
-- Ejecutar una sola vez en Supabase → SQL Editor → New query → Run.
-- No modifica pacientes, citas ni contraseñas.

create table if not exists public.activity_grades (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references auth.users(id) on delete cascade,
  activity_index integer not null check (activity_index between 0 and 15),
  score numeric(3,1) check (score is null or (score >= 0 and score <= 10)),
  status text not null default 'Pendiente' check (status in ('Pendiente','En curso','Entregada','Corregida')),
  notes text not null default '',
  published boolean not null default false,
  teacher_id uuid references auth.users(id),
  updated_at timestamptz not null default now(),
  unique (student_id, activity_index)
);

create index if not exists activity_grades_student_idx on public.activity_grades(student_id);
alter table public.activity_grades enable row level security;

-- El profesor puede consultar todas las notas; un alumno solo sus propias notas PUBLICADAS.
drop policy if exists "ilerna_grades_read" on public.activity_grades;
create policy "ilerna_grades_read" on public.activity_grades
for select to authenticated using (
  (student_id = (select auth.uid()) and published = true)
  or exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role = 'profesor' and p.active is true
  )
);

-- Solo un profesor activo puede insertar, editar o eliminar calificaciones.
drop policy if exists "ilerna_grades_insert" on public.activity_grades;
create policy "ilerna_grades_insert" on public.activity_grades
for insert to authenticated with check (
  teacher_id = (select auth.uid())
  and exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role = 'profesor' and p.active is true
  )
);
drop policy if exists "ilerna_grades_update" on public.activity_grades;
create policy "ilerna_grades_update" on public.activity_grades
for update to authenticated using (
  exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role = 'profesor' and p.active is true
  )
) with check (
  teacher_id = (select auth.uid())
  and exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role = 'profesor' and p.active is true
  )
);
drop policy if exists "ilerna_grades_delete" on public.activity_grades;
create policy "ilerna_grades_delete" on public.activity_grades
for delete to authenticated using (
  exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role = 'profesor' and p.active is true
  )
);

grant select,insert,update,delete on public.activity_grades to authenticated;
revoke all on public.activity_grades from anon;

-- Conserva borradores previos guardados en el espacio del profesor, si los hubiera.
-- Nunca publica automáticamente las notas antiguas.
insert into public.activity_grades(student_id, activity_index, score, status, notes, published, teacher_id)
select p.id,
       (g.obj->>'index')::integer,
       case when (g.obj->>'score') ~ '^(10([.]0)?|[0-9]([.][0-9])?)$'
            then (g.obj->>'score')::numeric(3,1) else null end,
       case when g.obj->>'status' in ('Pendiente','En curso','Entregada','Corregida')
            then g.obj->>'status' else 'Pendiente' end,
       coalesce(g.obj->>'notes',''),
       false,
       w.owner_id
from public.workspaces w
join public.profiles teacher on teacher.id=w.owner_id and teacher.role='profesor'
cross join lateral jsonb_array_elements(
  case when jsonb_typeof(w.data::jsonb->'grades')='array'
       then w.data::jsonb->'grades' else '[]'::jsonb end
) as g(obj)
join public.profiles p on p.username=g.obj->>'user'
where (g.obj->>'index') ~ '^(1[0-5]|[0-9])$'
on conflict (student_id,activity_index) do nothing;
