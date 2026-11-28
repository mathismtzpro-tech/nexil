-- À exécuter APRÈS schema.sql (Supabase > SQL Editor > New query > Run)

-- 1. Colonnes supplémentaires
-- La bannière/icône du serveur Discord est écrasée par le bot ; les images choisies sur le site sont à part.
alter table listings add column if not exists custom_banner_url text;
alter table listings add column if not exists custom_logo_url text;
alter table reviews  add column if not exists author_name text;
alter table reviews  add column if not exists author_avatar text;
alter table reviews  add constraint reviews_one_per_user unique (guild_id, author_id);
create index if not exists votes_recent on votes (guild_id, voter_id, created_at desc);

-- 2. Identifiant Discord de la personne connectée via Supabase Auth
create or replace function public.discord_id() returns text
language sql stable as $$ select auth.jwt() -> 'user_metadata' ->> 'provider_id' $$;

-- 3. Le propriétaire ne peut modifier QUE ces 4 colonnes de sa propre fiche
create policy "le proprietaire modifie sa fiche" on listings for update to authenticated
  using (owner_id = public.discord_id()) with check (owner_id = public.discord_id());
revoke update on listings from anon, authenticated;
grant update (description, tags, custom_banner_url, custom_logo_url) on listings to authenticated;

-- 4. Avis : réservés aux comptes Discord connectés, un seul par serveur et par personne
create policy "publier un avis" on reviews for insert to authenticated
  with check (author_id = public.discord_id());
create policy "supprimer son avis" on reviews for delete to authenticated
  using (author_id = public.discord_id());
revoke update on reviews from anon, authenticated;

-- 5. Vote : un par compte et par serveur toutes les 12 h, via une fonction (le compteur ne se modifie pas à la main)
create or replace function public.cast_vote(p_guild text) returns json
language plpgsql security definer set search_path = public as $$
declare uid text := public.discord_id();
begin
  if uid is null then raise exception 'connexion requise'; end if;
  if not exists (select 1 from listings where guild_id = p_guild and active) then
    raise exception 'fiche introuvable'; end if;
  if exists (select 1 from votes where guild_id = p_guild and voter_id = uid
             and created_at > now() - interval '12 hours') then
    raise exception 'deja vote, reessayez plus tard'; end if;
  insert into votes (guild_id, voter_id) values (p_guild, uid);
  update listings set votes = votes + 1 where guild_id = p_guild;
  return json_build_object('ok', true);
end $$;
revoke all on function public.cast_vote(text) from public, anon;
grant execute on function public.cast_vote(text) to authenticated;

-- 6. Stockage des bannières et logos (2 Mo max, GIF animés acceptés), un dossier par utilisateur
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('images', 'images', true, 2097152, array['image/png','image/jpeg','image/gif','image/webp'])
on conflict (id) do nothing;
create policy "images: envoi dans son dossier" on storage.objects for insert to authenticated
  with check (bucket_id = 'images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "images: modif dans son dossier" on storage.objects for update to authenticated
  using (bucket_id = 'images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "images: suppression dans son dossier" on storage.objects for delete to authenticated
  using (bucket_id = 'images' and (storage.foldername(name))[1] = auth.uid()::text);
