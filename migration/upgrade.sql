-- Existing CMS database only. Run with psql, not the Supabase SQL Editor.
\set ON_ERROR_STOP on
begin;
-- This upgrade targets the admin-based CMS, not the self-service membership fork.
do $$
begin
    if not exists (
        select 1 from information_schema.columns
        where table_schema = 'public' and table_name = 'users' and column_name = 'role'
    ) then
        raise exception 'Incompatible schema: users.role is missing. Do not apply the legacy CMS upgrade to a self-service database.';
    end if;
end;
$$;
\ir cms_supabase_policies.sql
\ir cms_username_login.sql
\ir cms_division_coordinator.sql
\ir cms_supabase_grants.sql
\ir cms_supabase_realtime.sql
\ir cms_task_collaboration.sql
\ir cms_task_versions.sql
\ir cms_orphan_upload_cleanup.sql
notify pgrst, 'reload schema';
commit;
