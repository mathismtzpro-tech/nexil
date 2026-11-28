-- À exécuter dans Supabase > SQL Editor (après les autres schémas)
create table if not exists tickets (
  id bigint generated always as identity primary key,
  guild_id text not null,
  channel_id text not null unique,
  number int not null,
  opener_id text not null,
  type_key text not null,
  reason text default '',
  status text not null default 'open',      -- open | closed | archived | deleted
  claimed_by text,
  security_off boolean default false,
  created_at timestamptz default now(),
  closed_at timestamptz,
  closed_by text,
  close_reason text
);
create index if not exists tickets_member on tickets (guild_id, opener_id, status);
-- Lisible uniquement par le bot (clé secrète) : RLS activée, aucune policy.
alter table tickets enable row level security;
