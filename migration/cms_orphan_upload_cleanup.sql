create or replace function public.is_unregistered_task_file(p_path text)
returns boolean language sql stable security definer set search_path = '' as $$
  select not exists (select 1 from public.attachments where file_path = p_path);
$$;
revoke all on function public.is_unregistered_task_file(text) from public, anon;
grant execute on function public.is_unregistered_task_file(text) to authenticated;
drop policy if exists "uploader can read unregistered task files" on storage.objects;
create policy "uploader can read unregistered task files" on storage.objects for select to authenticated
using (bucket_id = 'task-attachments' and owner_id = auth.uid()::text and public.is_unregistered_task_file(name));
drop policy if exists "uploader can remove unregistered task files" on storage.objects;
create policy "uploader can remove unregistered task files" on storage.objects for delete to authenticated
using (bucket_id = 'task-attachments' and owner_id = auth.uid()::text and public.is_unregistered_task_file(name));
