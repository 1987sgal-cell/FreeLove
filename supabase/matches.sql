begin;
create table if not exists public.fl_likes (
 sender uuid references public.profiles(id) on delete cascade,
 recipient uuid references public.profiles(id) on delete cascade,
 created_at timestamptz not null default now(),
 primary key(sender,recipient), check(sender<>recipient)
);
create table if not exists public.fl_blocks (
 blocker uuid references public.profiles(id) on delete cascade,
 blocked uuid references public.profiles(id) on delete cascade,
 primary key(blocker,blocked), check(blocker<>blocked)
);
alter table public.fl_likes enable row level security;
alter table public.fl_blocks enable row level security;
revoke all on public.fl_likes,public.fl_blocks from public,anon,authenticated;
create or replace function public.fl_like(target uuid) returns boolean
language plpgsql security definer set search_path='' as $$
declare me uuid:=auth.uid();
begin
 if me is null or me=target or not exists(select 1 from public.profiles p where p.id=me and p.birth_date::date <= (current_date-interval '18 years')::date) or not exists(select 1 from public.profiles p where p.id=target and p.discoverable and p.birth_date::date <= (current_date-interval '18 years')::date) then raise exception 'Profile unavailable'; end if;
 if exists(select 1 from public.fl_blocks b where (b.blocker=me and b.blocked=target) or (b.blocker=target and b.blocked=me)) then raise exception 'Profile unavailable'; end if;
 insert into public.fl_likes(sender,recipient) values(me,target) on conflict do nothing;
 return exists(select 1 from public.fl_likes where sender=target and recipient=me);
end; $$;
create or replace function public.fl_matches() returns table(profile_id uuid,display_name text)
language sql stable security definer set search_path='' as $$
 select p.id,p.display_name::text from public.fl_likes a join public.fl_likes b on b.sender=a.recipient and b.recipient=a.sender join public.profiles p on p.id=a.recipient
 where a.sender=auth.uid() and p.discoverable and p.birth_date::date <= (current_date-interval '18 years')::date
 and exists(select 1 from public.profiles me where me.id=auth.uid() and me.birth_date::date <= (current_date-interval '18 years')::date)
 and not exists(select 1 from public.fl_blocks x where (x.blocker=a.sender and x.blocked=a.recipient) or (x.blocker=a.recipient and x.blocked=a.sender)) limit 100;
$$;
revoke all on function public.fl_like(uuid),public.fl_matches() from public,anon;
grant execute on function public.fl_like(uuid),public.fl_matches() to authenticated;
commit;
-- Requires discovery.sql first. Blocking table is groundwork only; block UI and discovery exclusion require a later migration.
-- Test with fictional accounts before public use.
