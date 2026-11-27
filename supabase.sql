-- =========================================================
-- NUNO – database voor Supabase
-- Plak dit hele bestand in Supabase > SQL Editor en klik "Run".
-- =========================================================

create extension if not exists pgcrypto;

-- ---------- TABELLEN ----------
create table if not exists public.profiles (
  id         uuid primary key references auth.users on delete cascade,
  name       text not null,
  avatar     text not null default '😎',
  code       text not null unique,          -- vriendcode (6 tekens)
  created_at timestamptz not null default now()
);

create table if not exists public.friendships (
  a          uuid not null references public.profiles on delete cascade,
  b          uuid not null references public.profiles on delete cascade,
  created_at timestamptz not null default now(),
  primary key (a, b),
  check (a < b)
);

create table if not exists public.games (
  id         uuid primary key default gen_random_uuid(),
  host       uuid not null references public.profiles on delete cascade,
  members    uuid[] not null,
  joined     jsonb not null default '{}',
  names      jsonb not null default '{}',
  avatars    jsonb not null default '{}',
  status     text not null default 'lobby' check (status in ('lobby','playing','done')),
  st         jsonb,                         -- volledige spelstatus
  updated_at timestamptz not null default now()
);

-- ---------- BEVEILIGING (Row Level Security) ----------
alter table public.profiles    enable row level security;
alter table public.friendships enable row level security;
alter table public.games       enable row level security;

drop policy if exists "profielen lezen"    on public.profiles;
drop policy if exists "eigen profiel"      on public.profiles;
create policy "profielen lezen" on public.profiles for select to authenticated using (true);
create policy "eigen profiel"   on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists "vrienden lezen"     on public.friendships;
drop policy if exists "vriend verwijderen" on public.friendships;
create policy "vrienden lezen"     on public.friendships for select to authenticated using (auth.uid() in (a, b));
create policy "vriend verwijderen" on public.friendships for delete to authenticated using (auth.uid() in (a, b));

drop policy if exists "spellen lezen"      on public.games;
drop policy if exists "spel maken"         on public.games;
drop policy if exists "spel bijwerken"     on public.games;
drop policy if exists "spel verwijderen"   on public.games;
create policy "spellen lezen"    on public.games for select to authenticated using (auth.uid() = any(members));
create policy "spel maken"       on public.games for insert to authenticated
  with check (host = auth.uid() and auth.uid() = any(members) and cardinality(members) between 2 and 4);
create policy "spel bijwerken"   on public.games for update to authenticated
  using (auth.uid() = any(members)) with check (auth.uid() = any(members));
create policy "spel verwijderen" on public.games for delete to authenticated using (auth.uid() = any(members));

-- ---------- FUNCTIES ----------
-- Profiel maken met een unieke vriendcode
create or replace function public.create_profile(p_name text, p_avatar text)
returns public.profiles language plpgsql security definer set search_path = public as $$
declare
  v_code text; r public.profiles; i int;
  chars text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
begin
  if auth.uid() is null then raise exception 'niet ingelogd'; end if;
  select * into r from profiles where id = auth.uid();
  if found then return r; end if;
  loop
    v_code := '';
    for i in 1..6 loop
      v_code := v_code || substr(chars, 1 + floor(random() * length(chars))::int, 1);
    end loop;
    exit when not exists (select 1 from profiles where code = v_code);
  end loop;
  insert into profiles (id, name, avatar, code)
  values (auth.uid(), left(trim(p_name), 14), left(coalesce(p_avatar, '😎'), 8), v_code)
  returning * into r;
  return r;
end $$;

-- Vriend toevoegen met vriendcode
create or replace function public.add_friend(p_code text)
returns text language plpgsql security definer set search_path = public as $$
declare v_other uuid; v_name text;
begin
  if auth.uid() is null then raise exception 'niet ingelogd'; end if;
  select id, name into v_other, v_name from profiles where code = upper(trim(p_code));
  if v_other is null then return 'notfound'; end if;
  if v_other = auth.uid() then return 'self'; end if;
  insert into friendships (a, b)
  values (least(auth.uid(), v_other), greatest(auth.uid(), v_other))
  on conflict do nothing;
  if not found then return 'already'; end if;
  return 'ok:' || v_name;
end $$;

-- Meedoen met een uitnodiging
create or replace function public.join_game(p_game uuid)
returns void language plpgsql security definer set search_path = public as $$
declare p public.profiles;
begin
  select * into p from profiles where id = auth.uid();
  if p.id is null then raise exception 'geen profiel'; end if;
  update games set
    joined  = joined  || jsonb_build_object(auth.uid()::text, (extract(epoch from now()) * 1000)::bigint),
    names   = names   || jsonb_build_object(auth.uid()::text, p.name),
    avatars = avatars || jsonb_build_object(auth.uid()::text, p.avatar),
    updated_at = now()
  where id = p_game and status = 'lobby' and auth.uid() = any(members);
end $$;

revoke all on function public.create_profile(text, text) from public, anon;
revoke all on function public.add_friend(text)           from public, anon;
revoke all on function public.join_game(uuid)            from public, anon;
grant execute on function public.create_profile(text, text) to authenticated;
grant execute on function public.add_friend(text)           to authenticated;
grant execute on function public.join_game(uuid)            to authenticated;

-- ---------- LIVE UPDATES (Realtime) ----------
do $$ begin
  begin alter publication supabase_realtime add table public.games;       exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.friendships; exception when duplicate_object then null; end;
end $$;
