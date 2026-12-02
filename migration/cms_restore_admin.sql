-- Restore the local admin-based app without dropping self-service data.
alter table public.users add column if not exists role public.user_role not null default 'user';

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
    select exists (
        select 1
        from public.users
        where id = auth.uid()
          and role = 'admin'::public.user_role
    );
$$;

create or replace function public.can_manage_division(p_division_id bigint)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
    select exists (
        select 1
        from public.divisions d
        where d.id = p_division_id
          and (
              public.is_admin()
              or public.is_event_chair(d.event_id)
          )
    );
$$;

-- Pending/rejected requests must not become memberships during conversion.
create or replace function public.is_event_member(p_event_id bigint)
returns boolean language sql stable security definer set search_path = '' as $$
    select exists (
        select 1 from public.members m join public.divisions d on d.id = m.division_id
        where m.user_id = auth.uid() and d.event_id = p_event_id and m.status = 'approved'
    );
$$;

drop trigger if exists event_membership on public.events;
alter table public.members drop constraint if exists members_one_per_event;

-- The app sends division_id; keep the retained event_id column consistent.
create or replace function public.set_member_event()
returns trigger language plpgsql set search_path = '' as $$
begin
    if new.division_id is not null then
        select event_id into new.event_id from public.divisions where id = new.division_id;
    end if;
    return new;
end;
$$;
drop trigger if exists members_set_event on public.members;
create trigger members_set_event before insert or update of division_id on public.members
for each row execute function public.set_member_event();

drop policy if exists "users see own events" on public.events;
drop policy if exists "users create own events" on public.events;
drop policy if exists "chair deletes event" on public.events;
drop policy if exists "related users directory" on public.users;
drop policy if exists "members see own requests or approved event" on public.members;
drop policy if exists "event members read tasks" on public.tasks;

drop policy if exists "users can view related events" on public.events;
create policy "users can view related events"
on public.events
for select
to authenticated
using (public.can_access_event(id));

drop policy if exists "admin can create events" on public.events;
create policy "admin can create events"
on public.events
for insert
to authenticated
with check (public.is_admin());

drop policy if exists "admin can delete event" on public.events;
create policy "admin can delete event"
on public.events
for delete
to authenticated
using (public.is_admin());

drop policy if exists "event users can view tasks" on public.tasks;
create policy "event users can view tasks"
on public.tasks
for select
to authenticated
using (public.can_access_task(id));

-- Disable write RPCs for the superseded self-service flow; retain their data.
revoke execute on function public.request_join(text), public.review_member(bigint, boolean),
    public.assign_division(bigint, bigint), public.leave_event(bigint, uuid),
    public.update_invite(bigint, boolean, boolean) from public, anon, authenticated;
