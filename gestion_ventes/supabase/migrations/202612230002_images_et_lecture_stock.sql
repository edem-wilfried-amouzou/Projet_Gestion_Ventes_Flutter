-- Bucket privé des photos produits
insert into storage.buckets (id, name, public)
values ('images_produits', 'images_produits', false)
on conflict (id) do nothing;

drop policy if exists images_produits_lecture on storage.objects;
create policy images_produits_lecture
  on storage.objects for select to authenticated
  using (bucket_id = 'images_produits' and public.peut_lire_catalogue());

drop policy if exists images_produits_ajout on storage.objects;
create policy images_produits_ajout
  on storage.objects for insert to authenticated
  with check (bucket_id = 'images_produits' and public.peut_gerer_catalogue_stock());

drop policy if exists images_produits_modification on storage.objects;
create policy images_produits_modification
  on storage.objects for update to authenticated
  using (bucket_id = 'images_produits' and public.peut_gerer_catalogue_stock())
  with check (bucket_id = 'images_produits' and public.peut_gerer_catalogue_stock());

-- Le vendeur peut lire l'historique du stock (matrice des droits : lecture)
drop policy if exists stock_movements_read_managers on public.stock_movements;
drop policy if exists stock_movements_read_guard on public.stock_movements;

create policy stock_movements_read_managers
  on public.stock_movements for select to authenticated
  using (public.peut_lire_catalogue());

create policy stock_movements_read_guard
  on public.stock_movements as restrictive for select to authenticated
  using (public.peut_lire_catalogue());