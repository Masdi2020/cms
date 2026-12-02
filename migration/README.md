# Supabase schema setup

These scripts target the admin-based app in this repository.

To explicitly convert the newer self-service schema to this app, run
`psql "$DATABASE_URL" -f migration/restore_admin.sql`. This restores roles,
username login, admin event creation, and division memberships. It disables
self-service membership write RPCs and preserves existing data, including
unassigned membership requests. Those requests are not shown in the local app.
Assign the intended administrator's `public.users.role` to `admin` separately;
the conversion defaults restored roles to `user`.

`migration/tests/restore_admin.sql` tests the conversion and repeated application
in an empty disposable PostgreSQL database, including access restrictions.

For an existing CMS database, apply the current app's migrations atomically:

```sh
psql "$DATABASE_URL" -f migration/upgrade.sql
```

`DATABASE_URL` must be a PostgreSQL connection string for the intended Supabase
project, using a database administrator account. The app's anonymous API key
cannot apply schema changes. Keep database credentials out of the Flutter app.

The upgrade preserves existing tables and rows and can be run again. If existing
data violates the username or attachment constraints, the transaction fails
without applying the upgrade; resolve the reported conflicting data and retry.

To use the Supabase SQL Editor instead, generate a standalone SQL file:

```sh
{
  echo 'begin;'
  cat migration/cms_supabase_policies.sql migration/cms_username_login.sql \
      migration/cms_division_coordinator.sql migration/cms_supabase_grants.sql \
      migration/cms_supabase_realtime.sql migration/cms_task_collaboration.sql migration/cms_task_versions.sql migration/cms_orphan_upload_cleanup.sql
  echo "notify pgrst, 'reload schema';"
  echo 'commit;'
} > /tmp/cms_upgrade.sql
```

Paste `/tmp/cms_upgrade.sql` into the intended project's SQL Editor and run it.

For a new, empty project, first run `cms_supabase_full.sql`, then the upgrade.
Do not rerun the base schema on an existing database.

The upgrade covers profile usernames and login lookup, division coordinators,
row access policies, task attachment storage, database grants, and application realtime
updates. The admin user-management Edge Function is a separate deployment.

All seven application tables use Realtime. Each new attachment is inserted separately; older app versions using an upsert on task_id must be updated after this migration.

Task updates now require an expected version. All clients must use the updated app; stale writes are rejected instead of replacing newer edits.
