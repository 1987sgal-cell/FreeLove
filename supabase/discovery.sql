-- Review in Supabase SQL editor before executing. Existing profiles.id must be uuid.
begin;
alter table public.profiles enable row level security;
alter table public.profiles add column if not exists discoverable boolean not null default false;
create or replace function public.discover_profiles(p_min_age integer default 18,p_max_age integer default 100,p_city text default '')
returns table(profile_id uuid,display_name text,age integer,city text,bio text)
language sql stable security definer set search_path = ''
as $$
 select p.id,p.display_name::text,extract(year from age(current_date,p.birth_date::date))::integer,p.city::text,p.bio::text
 from public.profiles p
 where auth.uid() is not null
 and exists(select 1 from public.profiles me where me.id=auth.uid() and me.birth_date::date <= (current_date - interval '18 years')::date)
 and p.id <> auth.uid() and p.discoverable
 and p.birth_date::date <= (current_date - interval '18 years')::date
 and extract(year from age(current_date,p.birth_date::date)) between greatest(18,p_min_age) and least(120,p_max_age)
 and (coalesce(p_city,'')='' or strpos(lower(coalesce(p.city,'')),lower(p_city))>0)
 order by p.id limit 50;
$$;
revoke all on function public.discover_profiles(integer,integer,text) from public,anon;
grant execute on function public.discover_profiles(integer,integer,text) to authenticated;
commit;
-- Keep existing owner-only SELECT/INSERT/UPDATE policies; inspect them before enabling discovery.
-- Do not add a broad SELECT policy to profiles. Test with two fictional adult accounts.
