begin;
create table if not exists public.fl_reports (
 reporter uuid not null references public.profiles(id) on delete cascade,
 reported uuid not null references public.profiles(id) on delete cascade,
 reason text not null check(reason in ('fake','harassment','scam','underage','other')),
 created_at timestamptz not null default now(),
 primary key(reporter,reported), check(reporter<>reported)
);
alter table public.fl_reports enable row level security;
revoke all on public.fl_reports from public,anon,authenticated;
create or replace function public.fl_block(target uuid) returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or target=auth.uid() then raise exception 'Invalid target'; end if;
 insert into public.fl_blocks(blocker,blocked) values(auth.uid(),target) on conflict do nothing;
 delete from public.fl_likes where (sender=auth.uid() and recipient=target) or (sender=target and recipient=auth.uid());
end; $$;
create or replace function public.fl_report(target uuid,report_reason text) returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or target=auth.uid() then raise exception 'Invalid target'; end if;
 insert into public.fl_reports(reporter,reported,reason) values(auth.uid(),target,report_reason) on conflict do nothing;
end; $$;
create or replace function public.discover_profiles(p_min_age integer default 18,p_max_age integer default 100,p_city text default '')
returns table(profile_id uuid,display_name text,age integer,city text,bio text)
language sql stable security definer set search_path='' as $$
 select p.id,p.display_name::text,extract(year from age(current_date,p.birth_date::date))::integer,p.city::text,p.bio::text
 from public.profiles p where auth.uid() is not null
 and exists(select 1 from public.profiles me where me.id=auth.uid() and me.birth_date::date <= (current_date-interval '18 years')::date)
 and p.id<>auth.uid() and p.discoverable and p.birth_date::date <= (current_date-interval '18 years')::date
 and extract(year from age(current_date,p.birth_date::date)) between greatest(18,p_min_age) and least(120,p_max_age)
 and (coalesce(p_city,'')='' or strpos(lower(coalesce(p.city,'')),lower(p_city))>0)
 and not exists(select 1 from public.fl_blocks b where (b.blocker=auth.uid() and b.blocked=p.id) or (b.blocker=p.id and b.blocked=auth.uid()))
 order by p.id limit 50;
$$;
revoke all on function public.fl_block(uuid),public.fl_report(uuid,text),public.discover_profiles(integer,integer,text) from public,anon;
grant execute on function public.fl_block(uuid),public.fl_report(uuid,text),public.discover_profiles(integer,integer,text) to authenticated;
commit;
-- Requires discovery.sql, matches.sql and chat.sql. Reports are accessible to database administrators only; human review is required.
