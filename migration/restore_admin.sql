-- Explicit conversion from the self-service schema to the local admin app.
\set ON_ERROR_STOP on
begin;
\ir cms_restore_admin.sql
\ir cms_supabase_policies.sql
\ir cms_username_login.sql
\ir cms_division_coordinator.sql
\ir cms_supabase_grants.sql
\ir cms_supabase_realtime.sql
\ir cms_task_collaboration.sql
\ir cms_task_versions.sql
\ir cms_orphan_upload_cleanup.sql
-- Preserve the newer database's account-deletion access guard.
create or replace function public.can_access_event(p_event_id bigint)
returns boolean language sql stable security definer set search_path = '' as $$
    select exists (select 1 from public.users where id = auth.uid() and not deletion_pending)
    and (public.is_admin() or public.is_event_chair(p_event_id)
        or public.is_event_member(p_event_id)
        or exists (select 1 from public.divisions
                   where event_id = p_event_id and coordinator_id = auth.uid()));
$$;
notify pgrst, 'reload schema';
commit;
