-- À exécuter manuellement dans Supabase (SQL Editor). Non appliqué automatiquement.
create table if not exists public.wakti_fcm_tokens (
  token       text primary key,
  user_id     uuid not null references auth.users(id) on delete cascade,
  platform    text,
  lat         double precision,
  lng         double precision,
  method      int,
  updated_at  timestamptz not null default now()
);

alter table public.wakti_fcm_tokens enable row level security;

create policy "own tokens: select" on public.wakti_fcm_tokens
  for select to authenticated using (user_id = auth.uid());
create policy "own tokens: insert" on public.wakti_fcm_tokens
  for insert to authenticated with check (user_id = auth.uid());
create policy "own tokens: update" on public.wakti_fcm_tokens
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "own tokens: delete" on public.wakti_fcm_tokens
  for delete to authenticated using (user_id = auth.uid());
