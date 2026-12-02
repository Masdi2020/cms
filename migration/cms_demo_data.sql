-- Demo accounts must already exist in Supabase Auth; passwords stay in user.md.
begin;
select set_config('request.jwt.claim.sub',
    (select id::text from public.users where email = 'dimasramadhani876@gmail.com' and role = 'admin'), true);

do $$
declare
    admin_id uuid;
    chair_id uuid;
    member_id uuid;
    demo_event_id bigint;
    demo_division_id bigint;
    demo_task_id bigint;
    item record;
begin
    select id into strict admin_id from public.users where email = 'dimasramadhani876@gmail.com' and role = 'admin';
    select id into strict chair_id from public.users where username = 'masdi2005' and role = 'user';
    select id into strict member_id from public.users where username = 'masdi' and role = 'user';
    select id into demo_event_id from public.events where title = 'Festival Warga Rukun (Demo)' order by id limit 1;
    if demo_event_id is null then
        insert into public.events(title, start_date, end_date)
        values ('Festival Warga Rukun (Demo)', current_date + 14, current_date + 15)
        returning id into demo_event_id;
    end if;
    update public.events set description = 'Data contoh untuk mencoba alur admin, ketua panitia, dan anggota: persiapan festival warga dengan tiga divisi.',
        location = 'Balai Warga Rukun', start_date = current_date + 14, end_date = current_date + 15,
        ketua_panitia_id = chair_id
    where id = demo_event_id;

    for item in select * from (values
        ('Acara', 'Susun rundown acara', 'Susun jadwal pembukaan, pentas warga, dan penutupan.', 'high', 'done', 3),
        ('Acara', 'Koordinasi pengisi acara', 'Konfirmasi pengisi acara dan kebutuhan panggung.', 'high', 'in_progress', 5),
        ('Logistik', 'Inventaris perlengkapan', 'Periksa meja, kursi, tenda, dan perangkat suara.', 'medium', 'done', 4),
        ('Logistik', 'Atur konsumsi panitia', 'Catat jumlah panitia dan kebutuhan konsumsi.', 'medium', 'todo', 8),
        ('Publikasi', 'Buat materi publikasi', 'Siapkan poster digital dan teks undangan warga.', 'high', 'in_progress', 6),
        ('Publikasi', 'Jadwalkan pengumuman', 'Susun jadwal publikasi pengumuman festival.', 'low', 'todo', 10)
    ) as seed(division_name, title, description, priority, status, days_until_due)
    loop
        insert into public.divisions(event_id, name, coordinator_id)
        values (demo_event_id, item.division_name, chair_id)
        on conflict (event_id, name) do update set coordinator_id = excluded.coordinator_id
        returning id into demo_division_id;

        insert into public.members(user_id, division_id)
        values (chair_id, demo_division_id), (member_id, demo_division_id)
        on conflict (user_id, division_id) do update set status = 'approved';

        select id into demo_task_id from public.tasks
        where division_id = demo_division_id and title = item.title order by id limit 1;
        if demo_task_id is null then
            insert into public.tasks(division_id, title) values (demo_division_id, item.title)
            returning id into demo_task_id;
        end if;
        update public.tasks set description = item.description, version = version + 1,
            assigned_to = member_id, priority = item.priority::public.task_priority,
            status = item.status::public.task_status,
            deadline = current_date + item.days_until_due + time '17:00'
        where id = demo_task_id;

        insert into public.comments(task_id, user_id, comment)
        select demo_task_id, chair_id, 'Contoh: silakan perbarui status tugas sesuai progres pekerjaan.'
        where not exists (select 1 from public.comments where task_id = demo_task_id
            and user_id = chair_id and comment = 'Contoh: silakan perbarui status tugas sesuai progres pekerjaan.');
    end loop;

    assert (select count(*) = 3 from public.divisions where event_id = demo_event_id), 'Expected three demo divisions';
    assert (select count(*) = 6 from public.tasks t join public.divisions d on d.id=t.division_id
            where d.event_id=demo_event_id and t.assigned_to=member_id), 'Expected six assigned demo tasks';
    assert (select count(*) = 6 from public.members m join public.divisions d on d.id=m.division_id
            where d.event_id=demo_event_id and m.user_id in (chair_id, member_id)), 'Expected six division memberships';
end;
$$;
commit;
