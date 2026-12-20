-- Carnet de ruches : synchronisation entre appareils.
-- À coller une seule fois dans Supabase > SQL Editor, puis « Run ».
-- Le script peut être relancé sans rien effacer.

-- 1. Une ligne par fiche (rucher, ruche, visite, action, réglages).
create table if not exists public.fiches (
  user_id uuid not null default auth.uid() references auth.users(id),
  col text not null,
  id text not null,
  data jsonb not null default '{}'::jsonb,
  maj text not null default '',
  supprime boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (user_id, col, id)
);
create index if not exists fiches_depuis on public.fiches (user_id, updated_at);

-- 2. Chaque version remplacée est recopiée ici : rien ne se perd.
create table if not exists public.fiches_historique (
  num bigint generated always as identity primary key,
  user_id uuid not null,
  col text not null,
  id text not null,
  data jsonb,
  maj text,
  supprime boolean,
  remplace_le timestamptz not null default now()
);

-- 3. Sécurité au niveau des lignes : chacun ne voit que ses propres fiches.
alter table public.fiches enable row level security;
alter table public.fiches_historique enable row level security;

drop policy if exists "lire ses fiches" on public.fiches;
drop policy if exists "ajouter ses fiches" on public.fiches;
drop policy if exists "modifier ses fiches" on public.fiches;
drop policy if exists "lire son historique" on public.fiches_historique;
create policy "lire ses fiches" on public.fiches
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "ajouter ses fiches" on public.fiches
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "modifier ses fiches" on public.fiches
  for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "lire son historique" on public.fiches_historique
  for select to authenticated using ((select auth.uid()) = user_id);
-- Aucune règle « delete » : l'application ne peut rien effacer.

revoke all on public.fiches, public.fiches_historique from anon;
revoke delete, truncate on public.fiches, public.fiches_historique from authenticated;
grant select, insert, update on public.fiches to authenticated;
grant select on public.fiches_historique to authenticated;

-- 4. Une version plus ancienne n'écrase jamais une plus récente,
--    et l'ancienne version est archivée avant chaque remplacement.
create or replace function public.fiches_avant_maj()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.maj <= old.maj then
    return null;
  end if;
  insert into public.fiches_historique (user_id, col, id, data, maj, supprime)
    values (old.user_id, old.col, old.id, old.data, old.maj, old.supprime);
  new.user_id := old.user_id;
  new.updated_at := now();
  return new;
end $$;

create or replace function public.fiches_avant_ajout()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists fiches_avant_maj on public.fiches;
create trigger fiches_avant_maj before update on public.fiches
  for each row execute function public.fiches_avant_maj();
drop trigger if exists fiches_avant_ajout on public.fiches;
create trigger fiches_avant_ajout before insert on public.fiches
  for each row execute function public.fiches_avant_ajout();
