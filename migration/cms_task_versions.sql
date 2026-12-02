alter table public.tasks add column if not exists version bigint not null default 1;
create or replace function public.check_task_version() returns trigger
language plpgsql set search_path = '' as $$
begin
  -- Foreign-key cascades also advance the version.
  if pg_trigger_depth() > 1 and new.version = old.version then
    new.version := old.version + 1;
  end if;
  if new.version is distinct from old.version + 1 then
    raise exception using errcode = '40001', message = 'Task version conflict';
  end if;
  return new;
end;
$$;
drop trigger if exists check_task_version on public.tasks;
create trigger check_task_version before update on public.tasks
for each row execute function public.check_task_version();
