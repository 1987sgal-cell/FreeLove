begin;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('profile-photos','profile-photos',false,200000,array['image/jpeg'])
on conflict (id) do update set public=false,file_size_limit=200000,allowed_mime_types=array['image/jpeg'];
create policy fl_photo_owner_select on storage.objects for select to authenticated using (bucket_id='profile-photos' and name in (auth.uid()::text||'/1.jpg',auth.uid()::text||'/2.jpg',auth.uid()::text||'/3.jpg'));
create policy fl_photo_owner_insert on storage.objects for insert to authenticated with check (bucket_id='profile-photos' and name in (auth.uid()::text||'/1.jpg',auth.uid()::text||'/2.jpg',auth.uid()::text||'/3.jpg'));
create policy fl_photo_owner_update on storage.objects for update to authenticated using (bucket_id='profile-photos' and name in (auth.uid()::text||'/1.jpg',auth.uid()::text||'/2.jpg',auth.uid()::text||'/3.jpg')) with check (bucket_id='profile-photos' and name in (auth.uid()::text||'/1.jpg',auth.uid()::text||'/2.jpg',auth.uid()::text||'/3.jpg'));
create policy fl_photo_owner_delete on storage.objects for delete to authenticated using (bucket_id='profile-photos' and name in (auth.uid()::text||'/1.jpg',auth.uid()::text||'/2.jpg',auth.uid()::text||'/3.jpg'));
commit;
-- Review existing storage policies for overlapping grants before deployment.
-- Photos are owner-only until a separately reviewed discovery policy is installed.
