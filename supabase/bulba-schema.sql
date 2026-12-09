-- Potato Cave: one cloud save per authenticated user.
create table if not exists public.bulba_pets (
  user_id uuid primary key references auth.users(id) on delete cascade,
  snapshot jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.bulba_pets enable row level security;

drop policy if exists "Users can read their own Bulba" on public.bulba_pets;
create policy "Users can read their own Bulba"
  on public.bulba_pets for select
  to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert their own Bulba" on public.bulba_pets;
create policy "Users can insert their own Bulba"
  on public.bulba_pets for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update their own Bulba" on public.bulba_pets;
create policy "Users can update their own Bulba"
  on public.bulba_pets for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

revoke all on public.bulba_pets from anon;
grant select, insert, update on public.bulba_pets to authenticated;
