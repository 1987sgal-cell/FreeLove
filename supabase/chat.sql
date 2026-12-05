begin;
create table if not exists public.fl_messages (
 id bigint generated always as identity primary key,
 sender uuid not null references public.profiles(id) on delete cascade,
 recipient uuid not null references public.profiles(id) on delete cascade,
 body text not null check(char_length(btrim(body)) between 1 and 2000),
 created_at timestamptz not null default now(), check(sender<>recipient)
);
create index if not exists fl_messages_pair_idx on public.fl_messages(sender,recipient,id desc);
alter table public.fl_messages enable row level security;
revoke all on public.fl_messages from public,anon,authenticated;
create or replace function public.fl_can_chat(target uuid) returns boolean language sql stable security definer set search_path='' as $$
 select auth.uid() is not null and target<>auth.uid()
 and exists(select 1 from public.fl_likes where sender=auth.uid() and recipient=target)
 and exists(select 1 from public.fl_likes where sender=target and recipient=auth.uid())
 and (select count(*) from public.profiles p where p.id in (auth.uid(),target) and p.birth_date::date <= (current_date-interval '18 years')::date and p.discoverable)=2
 and not exists(select 1 from public.fl_blocks where (blocker=auth.uid() and blocked=target) or (blocker=target and blocked=auth.uid()));
$$;
create or replace function public.fl_send(target uuid,message_text text) returns void language plpgsql security definer set search_path='' as $$
begin
 if not coalesce(public.fl_can_chat(target),false) then raise exception 'Chat unavailable'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(auth.uid()::text,0));
 if (select count(*) from public.fl_messages where sender=auth.uid() and created_at>now()-interval '1 minute')>=15 then raise exception 'Rate limit'; end if;
 insert into public.fl_messages(sender,recipient,body) values(auth.uid(),target,btrim(message_text));
end; $$;
create or replace function public.fl_chat(target uuid) returns table(message_id bigint,mine boolean,body text,created_at timestamptz) language sql stable security definer set search_path='' as $$
 select m.id,m.sender=auth.uid(),m.body,m.created_at from public.fl_messages m
 where public.fl_can_chat(target) and ((m.sender=auth.uid() and m.recipient=target) or (m.sender=target and m.recipient=auth.uid()))
 order by m.id desc limit 100;
$$;
revoke all on function public.fl_can_chat(uuid),public.fl_send(uuid,text),public.fl_chat(uuid) from public,anon;
grant execute on function public.fl_send(uuid,text),public.fl_chat(uuid) to authenticated;
commit;
-- Requires discovery.sql and matches.sql. Test access denial for unrelated and blocked accounts.
