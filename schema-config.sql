-- À exécuter dans Supabase > SQL Editor (après schema.sql et schema-site.sql)
create table if not exists guild_settings (
  guild_id text not null,
  module text not null,
  data jsonb not null default '{}',
  updated_at timestamptz default now(),
  primary key (guild_id, module)
);
create table if not exists invite_joins (
  id bigint generated always as identity primary key,
  guild_id text not null,
  member_id text not null,
  inviter_id text,
  code text,
  joined_at timestamptz default now(),
  left_at timestamptz
);
create index if not exists invite_joins_inviter on invite_joins (guild_id, inviter_id);
create index if not exists invite_joins_member on invite_joins (guild_id, member_id);
-- RLS activée et AUCUNE policy : ces tables ne sont lisibles que par le bot (clé secrète), jamais par le site.
alter table guild_settings enable row level security;
alter table invite_joins enable row level security;
