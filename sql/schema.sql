-- À exécuter dans Supabase > SQL Editor
create table if not exists listings (
  guild_id text primary key,
  owner_id text not null,
  name text not null,
  description text default '',
  tags text[] default '{}',
  icon_url text,
  banner_url text,
  invite_code text,
  members int default 0,
  online int default 0,
  votes int default 0,
  bumped_at timestamptz,
  remind_enabled boolean default false,
  remind_channel text,
  remind_sent boolean default false,
  active boolean default true,
  created_at timestamptz default now(),
  constraint max_5_tags check (coalesce(array_length(tags,1),0) <= 5)
);
create table if not exists reviews (
  id bigint generated always as identity primary key,
  guild_id text references listings(guild_id) on delete cascade,
  author_id text not null,
  rating int check (rating between 1 and 5),
  body text check (char_length(body) between 5 and 300),
  created_at timestamptz default now()
);
create table if not exists votes (
  id bigint generated always as identity primary key,
  guild_id text references listings(guild_id) on delete cascade,
  voter_id text not null,
  created_at timestamptz default now()
);
create index if not exists listings_rank on listings (active, bumped_at desc);
alter table listings enable row level security;
alter table reviews enable row level security;
alter table votes enable row level security;
-- Lecture publique. Aucune écriture publique : tout passe par le bot ou une fonction serveur (clé service).
create policy "lecture fiches" on listings for select using (active);
create policy "lecture avis" on reviews for select using (true);
