-- Potato Cave: безопасное облачное сохранение одного питомца на анонимный профиль.
-- Выполни этот файл целиком в Supabase → SQL Editor → New query.

create table if not exists public.pet_saves (
  user_id uuid primary key references auth.users(id) on delete cascade,
  state jsonb not null,
  updated_at timestamptz not null default now()
);

alter table public.pet_saves enable row level security;

drop policy if exists "Users can read their own pet save" on public.pet_saves;
create policy "Users can read their own pet save"
on public.pet_saves for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists "Users can insert their own pet save" on public.pet_saves;
create policy "Users can insert their own pet save"
on public.pet_saves for insert
to authenticated
with check (auth.uid() = user_id);

drop policy if exists "Users can update their own pet save" on public.pet_saves;
create policy "Users can update their own pet save"
on public.pet_saves for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

grant select, insert, update on public.pet_saves to authenticated;
