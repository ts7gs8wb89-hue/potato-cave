-- N1 Training Journal: secure per-user cloud storage
create table if not exists public.journal_data (
  user_id uuid primary key references auth.users(id) on delete cascade,
  payload jsonb not null default '{"logs":{},"body":[]}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.journal_data enable row level security;

drop policy if exists "Users can read their own journal" on public.journal_data;
create policy "Users can read their own journal"
  on public.journal_data for select
  to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert their own journal" on public.journal_data;
create policy "Users can insert their own journal"
  on public.journal_data for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update their own journal" on public.journal_data;
create policy "Users can update their own journal"
  on public.journal_data for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

revoke all on public.journal_data from anon;
grant select, insert, update on public.journal_data to authenticated;
