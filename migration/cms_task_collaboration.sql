-- Preserve existing attachments; new uploads are independent rows.
alter table public.attachments drop constraint if exists attachments_task_unique;
do $$
declare target text;
begin
  foreach target in array array['comments', 'attachments'] loop
    if not exists (select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = target) then
      execute format('alter publication supabase_realtime add table public.%I', target);
    end if;
  end loop;
end;
$$;
