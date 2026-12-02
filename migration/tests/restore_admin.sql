-- Run only in an empty, disposable PostgreSQL database:
-- psql -v ON_ERROR_STOP=1 -f migration/tests/restore_admin.sql
\set ON_ERROR_STOP on
create role anon;
create role authenticated;
create role service_role bypassrls;
create schema auth;
create schema storage;
create table auth.users (id uuid primary key, email text, raw_user_meta_data jsonb);
create function auth.uid() returns uuid language sql stable as $$
    select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;
grant usage on schema auth to authenticated;
create table storage.buckets (id text primary key, name text, public boolean, file_size_limit bigint, allowed_mime_types text[]);
create table storage.objects (id bigint, bucket_id text, name text);
alter table storage.objects enable row level security;
create publication supabase_realtime;
\ir ../cms_supabase_full.sql
-- Model the relevant drift introduced by the self-service migrations.
alter table public.users drop column role;
alter table public.users add column deletion_pending boolean not null default false;
alter table public.members alter column division_id drop not null;
alter table public.members add column event_id bigint not null references public.events(id);
alter table public.members add column status text not null default 'approved';
alter table public.members add constraint members_one_per_event unique(event_id, user_id);
create function public.request_join(text) returns void language sql as $$ select; $$;
create function public.review_member(bigint, boolean) returns void language sql as $$ select; $$;
create function public.assign_division(bigint, bigint) returns void language sql as $$ select; $$;
create function public.leave_event(bigint, uuid) returns void language sql as $$ select; $$;
create function public.update_invite(bigint, boolean, boolean) returns void language sql as $$ select; $$;
\ir ../restore_admin.sql
\ir ../restore_admin.sql
begin;
insert into auth.users values
 ('00000000-0000-0000-0000-000000000001','admin@example.test','{"username":"Admin"}'),
 ('00000000-0000-0000-0000-000000000002','member@example.test','{"username":"Member"}'),
 ('00000000-0000-0000-0000-000000000003','coordinator@example.test','{}');
update public.users set role='admin' where email='admin@example.test';
set local role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
insert into public.events(id,title,start_date,end_date) values(1,'Test',current_date,current_date);
insert into public.divisions(id,event_id,name,coordinator_id) values
 (1,1,'First','00000000-0000-0000-0000-000000000003'),(2,1,'Second',null);
insert into public.members(user_id,division_id) values
 ('00000000-0000-0000-0000-000000000002',1),('00000000-0000-0000-0000-000000000002',2);
do $$ begin
 assert (select count(*)=2 from public.members where event_id=1), 'App membership writes must derive event_id and allow multiple divisions';
 assert public.email_for_username(' MEMBER ')='member@example.test', 'Username login must work';
end $$;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000003',true);
do $$ begin
 assert (select count(*)=1 from public.events), 'Coordinator must see their event without membership';
 assert not public.can_manage_division(1), 'Coordinator must not manage tasks';
end $$;
update public.divisions set name='Renamed' where id=1;
do $$ begin
 assert (select name='Renamed' from public.divisions where id=1);
 begin
   update public.users set role='admin' where id=auth.uid();
   raise exception 'Unexpected role escalation';
 exception when insufficient_privilege then null;
 end;
 begin
   insert into public.events(title,start_date,end_date) values('Forbidden',current_date,current_date);
   raise exception 'Non-admin created an event';
 exception when insufficient_privilege then null;
 end;
 assert not has_function_privilege('authenticated','public.request_join(text)','execute');
end $$;
reset role;
update public.users set deletion_pending=true where id='00000000-0000-0000-0000-000000000003';
set local role authenticated;
do $$ begin
 assert not public.can_access_event(1), 'Account deletion must still block event access';
end $$;
rollback;
