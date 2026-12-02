import '../templates/realtime_reload.dart';
import '../templates/action_hero.dart';
import '../templates/measured_action.dart';
import '../organisms/membership_sheet.dart';
import '../../models/event_member.dart';
import '../templates/responsive_grid.dart';
import '../theme/app_spacing.dart';
import '../../controllers/event_controller.dart';
import '../molecules/event_info_row.dart';
import '../molecules/metric_card.dart';

import 'package:flutter/material.dart';

import '../../models/db_row.dart';
import '../../models/page_data.dart';
import '../../models/task_labels.dart';
import '../../models/form_field.dart';
import '../../services/cms_service.dart';
import '../../utils/formatters.dart';
import '../templates/responsive_content.dart';
import '../organisms/record_editor.dart';
import '../organisms/confirm_delete.dart';
import '../molecules/error_notice.dart';
import '../molecules/empty_state.dart';
import '../molecules/loading_state.dart';
import '../molecules/load_error.dart';

import 'division_page.dart';

class EventPage extends StatefulWidget {
  const EventPage({
    super.key,
    required this.service,
    required this.event,
    required this.profile,
    required this.users,
  });
  final CmsService service;
  final DbRow event, profile;
  final List<DbRow> users;
  @override
  State<EventPage> createState() => _EventPageState();
}

class _EventPageState extends State<EventPage>
    with WidgetsBindingObserver, RealtimeReload {
  double actionHeight = 0;
  DbRow get viewEvent => current?.event ?? widget.event;
  DbRow get viewProfile => current?.profile ?? widget.profile;
  List<DbRow> get viewUsers => current?.users ?? widget.users;
  EventData? current;
  late Future<EventData> future;
  late final void Function() stopWatching;
  int tab = 0;
  CmsService get service => widget.service;
  late final controller = EventController(service, viewEvent);
  bool get admin => viewProfile['role'] == 'admin';
  bool get manager => admin || viewEvent['ketua_panitia_id'] == service.uid;
  @override
  void initState() {
    super.initState();
    future = _load()..ignore();
    stopWatching = controller.watchData(() {
      if (mounted) reload();
    });
  }

  @override
  void dispose() {
    stopWatching();
    super.dispose();
  }

  Future<EventData> _load() => controller.load();

  @override
  void reload() {
    setState(() {
      future = _load()..ignore();
    });
  }

  Future<void> addDivision() async {
    final result = await editRecord(
      context,
      title: 'Tambah divisi',
      fields: const [Field('name', 'Nama divisi')],
      save: (values) => controller.addDivision(values),
    );
    if (result == true) reload();
  }

  Future<void> memberEditor(List<DbRow> divisions, [DbRow? member]) async {
    final result = await editRecord(
      context,
      title: member == null
          ? 'Tambah anggota'
          : 'Edit divisi ${memberName(member['user_id'])}',
      initial: member == null
          ? null
          : {...member, 'division_id': member['division_id'].toString()},
      fields: [
        Field(
          'division_id',
          'Divisi',
          options: {for (final d in divisions) d['id'].toString(): d['name']},
        ),
        if (member == null)
          Field(
            'user_id',
            'Pengguna',
            options: {
              for (final u in viewUsers)
                u['id']: '${u['name']} • ${u['email']}',
            },
          ),
      ],
      save: (v) => controller.saveMember({
        ...v,
        if (member != null) 'user_id': member['user_id'],
      }, member?['id']),
    );
    if (result == true) reload();
  }

  Future<void> taskEditor(
    List<DbRow> divisions,
    List<DbRow> members, [
    DbRow? task,
  ]) async {
    final memberIds = members
        .where((m) => divisions.any((d) => d['id'] == m['division_id']))
        .map((m) => m['user_id'])
        .toSet();
    final result = await editRecord(
      context,
      title: task == null ? 'Buat tugas' : 'Edit tugas',
      initial: task == null
          ? null
          : {...task, 'division_id': task['division_id'].toString()},
      fields: [
        const Field('title', 'Judul tugas'),
        const Field('description', 'Deskripsi', required: false, lines: 3),
        Field(
          'division_id',
          'Divisi',
          options: {for (final d in divisions) d['id'].toString(): d['name']},
        ),
        Field(
          'assigned_to',
          'PIC',
          required: false,
          options: {
            for (final u in viewUsers.where((u) => memberIds.contains(u['id'])))
              u['id']: u['name'],
          },
        ),
        const Field('deadline', 'Deadline', kind: 'datetime', required: false),
        const Field('priority', 'Prioritas', options: priorityLabels),
        const Field('status', 'Status', options: statusLabels),
      ],
      save: (v) => controller.saveTask(v, task),
    );
    if (result == true) reload();
  }

  String divisionName(List<DbRow> divisions, DbRow member) =>
      divisions
          .where((d) => d['id'] == member['division_id'])
          .map((d) => d['name'] as String)
          .firstOrNull ??
      '-';

  String memberName(Object userId) =>
      viewUsers
          .where((u) => u['id'] == userId)
          .map((u) => u['name'] as String)
          .firstOrNull ??
      'Pengguna';

  Future<void> manageMembership(
    EventMember person,
    List<DbRow> divisions,
  ) async {
    final name = memberName(person.userId);
    final choice = await showMembershipSheet(
      context,
      name: name,
      person: person,
      divisions: divisions,
    );
    if (choice == null || !mounted) return;
    if (!choice.remove) {
      await memberEditor(divisions, choice.member);
      return;
    }
    final division = divisionName(divisions, choice.member);
    if (!await confirmDelete(
      context,
      name,
      action: 'Keluarkan',
      title: 'Keluarkan dari $division?',
      message:
          '$name akan dikeluarkan dari divisi $division. Akun pengguna dan keanggotaan di divisi lain tetap ada.',
    )) {
      return;
    }
    if (!mounted) return;
    try {
      await controller.deleteMember(choice.member['id']);
      if (!mounted) return;
      reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name dikeluarkan dari divisi $division.')),
      );
    } catch (e) {
      if (mounted) notifyError(context, e);
    }
  }

  Future<void> editEvent() async {
    final result = await editRecord(
      context,
      title: 'Edit event',
      initial: viewEvent,
      fields: const [
        Field('title', 'Nama event'),
        Field('description', 'Deskripsi', required: false, lines: 3),
        Field('location', 'Lokasi'),
        Field('start_date', 'Tanggal mulai', kind: 'date'),
        Field('end_date', 'Tanggal selesai', kind: 'date'),
      ],
      save: (values) async {
        await controller.saveEvent(values);
      },
    );
    if (result == true && mounted) reload();
  }

  Future<void> editChair() async {
    final result = await editRecord(
      context,
      title: viewEvent['ketua_panitia_id'] == null
          ? 'Tetapkan ketua panitia'
          : 'Ubah ketua panitia',
      initial: viewEvent,
      fields: [
        Field(
          'ketua_panitia_id',
          'Ketua panitia',
          options: {for (final u in viewUsers) u['id']: u['name']},
        ),
      ],
      save: (values) async {
        await controller.saveEvent(values);
      },
    );
    if (result == true && mounted) reload();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<EventData>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          appBar: AppBar(),
          body: LoadError(snapshot.error!, reload),
        );
      }
      current = snapshot.data;
      final divisions = snapshot.hasData ? snapshot.data!.divisions : <DbRow>[];
      final members = snapshot.data?.members ?? <DbRow>[];
      final people = EventMember.group(members);
      final tasks = snapshot.data?.tasks ?? <DbRow>[];
      return Scaffold(
        appBar: AppBar(
          title: Text(
            viewEvent['title'],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            if (manager || admin)
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'edit') {
                    await editEvent();
                    return;
                  }
                  if (v == 'chair') {
                    await editChair();
                    return;
                  }
                  if (v == 'refresh') {
                    reload();
                    return;
                  }
                  if (v == 'delete') {
                    if (!await confirmDelete(context, viewEvent['title'])) {
                      return;
                    }
                    try {
                      await controller.deleteEvent();
                      if (context.mounted) Navigator.pop(context);
                    } catch (e) {
                      if (context.mounted) notifyError(context, e);
                    }
                  }
                },
                itemBuilder: (_) => [
                  if (manager)
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit event'),
                    ),
                  if (admin)
                    PopupMenuItem(
                      value: 'chair',
                      child: Text(
                        viewEvent['ketua_panitia_id'] == null
                            ? 'Tetapkan ketua panitia'
                            : 'Ubah ketua panitia',
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'refresh',
                    child: Text('Muat ulang'),
                  ),
                  if (admin)
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Hapus event'),
                    ),
                ],
              ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (v) => setState(() => tab = v),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              label: 'Ringkasan',
            ),
            NavigationDestination(
              icon: Icon(Icons.hub_outlined),
              label: 'Divisi',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              label: 'Anggota',
            ),
          ],
        ),
        floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
        floatingActionButton: SizedBox(
          child: manager && snapshot.hasData && tab > 0
              ? PopInAction(
                  onHeightChanged: (height) =>
                      setState(() => actionHeight = height),
                  child: ActionHero(
                    tag: 'event-action-${viewEvent['id']}',
                    child: FloatingActionButton.extended(
                      heroTag: null,
                      onPressed: () {
                        if (tab == 1) addDivision();
                        if (tab == 2) memberEditor(divisions);
                      },
                      icon: const Icon(Icons.add),
                      label: Text(['', 'Tambah divisi', 'Tambah anggota'][tab]),
                    ),
                  ),
                )
              : null,
        ),
        body: !snapshot.hasData
            ? snapshot.hasError
                  ? LoadError(snapshot.error!, reload)
                  : const LoadingState()
            : RefreshIndicator(
                onRefresh: () async {
                  reload();
                  await future;
                },
                child: ResponsiveContent(
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: AppSpacing.of(context).pageWithAction(
                      manager && snapshot.hasData && tab > 0 ? actionHeight : 0,
                    ),
                    children: [
                      if (tab == 0) ...[
                        Card(
                          margin: EdgeInsets.only(
                            bottom: AppSpacing.of(context).xl,
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(
                              AppSpacing.of(context).card,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Informasi event',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                if ((viewEvent['description'] as String?)
                                        ?.isNotEmpty ??
                                    false) ...[
                                  SizedBox(height: AppSpacing.of(context).sm),
                                  Text(viewEvent['description']),
                                ],
                                SizedBox(height: AppSpacing.of(context).md),
                                EventInfoRow(
                                  icon: Icons.place_outlined,
                                  text:
                                      viewEvent['location'] ??
                                      'Lokasi belum ditentukan',
                                ),
                                SizedBox(height: AppSpacing.of(context).sm),
                                EventInfoRow(
                                  icon: Icons.calendar_month_outlined,
                                  text:
                                      '${dateLabel(viewEvent['start_date'])} – ${dateLabel(viewEvent['end_date'])}',
                                ),
                                SizedBox(height: AppSpacing.of(context).sm),
                                EventInfoRow(
                                  icon: Icons.person_outline,
                                  text:
                                      'Ketua: ${viewUsers.where((u) => u['id'] == viewEvent['ketua_panitia_id']).map((u) => u['name']).firstOrNull ?? 'Belum ditetapkan'}',
                                ),
                              ],
                            ),
                          ),
                        ),
                        ResponsiveGrid(
                          minItemWidth: 150,
                          children: [
                            for (final item in {
                              'Divisi': divisions.length,
                              'Anggota': people.length,
                              'Tugas': tasks.length,
                              'Belum dimulai': tasks
                                  .where((t) => t['status'] == 'todo')
                                  .length,
                              'Sedang dikerjakan': tasks
                                  .where((t) => t['status'] == 'in_progress')
                                  .length,
                              'Selesai': tasks
                                  .where((t) => t['status'] == 'done')
                                  .length,
                            }.entries)
                              MetricCard(
                                label: item.key,
                                value: item.value,
                                icon: switch (item.key) {
                                  'Divisi' => Icons.hub_outlined,
                                  'Anggota' => Icons.people_outline,
                                  'Tugas' => Icons.checklist_outlined,
                                  'Belum dimulai' => Icons.pending_actions,
                                  'Sedang dikerjakan' => Icons.autorenew,
                                  _ => Icons.task_alt_outlined,
                                },
                              ),
                          ],
                        ),
                        SizedBox(height: AppSpacing.of(context).xl),
                        Card(
                          child: Padding(
                            padding: EdgeInsets.all(
                              AppSpacing.of(context).card,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Progres penyelesaian',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                    ),
                                    Text(
                                      '${(taskProgress(tasks) * 100).round()}%',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                          ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: AppSpacing.of(context).md),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: LinearProgressIndicator(
                                    minHeight: 10,
                                    value: taskProgress(tasks),
                                  ),
                                ),
                                SizedBox(height: AppSpacing.of(context).sm),
                                Text(
                                  tasks.isEmpty
                                      ? 'Tambahkan tugas untuk mulai melacak progres.'
                                      : '${tasks.where((t) => t['status'] == 'done').length} dari ${tasks.length} tugas selesai',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ] else if (tab == 1) ...[
                        if (divisions.isEmpty)
                          const EmptyState(
                            'Divisi membantu membagi kepanitiaan berdasarkan tanggung jawab.',
                            icon: Icons.hub_outlined,
                          ),
                        for (final d in divisions)
                          Card(
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DivisionDetailPage(
                                      service: service,
                                      event: viewEvent,
                                      division: d,
                                      profile: viewProfile,
                                      users: viewUsers,
                                    ),
                                  ),
                                );
                                if (mounted) reload();
                              },
                              title: Text(d['name']),
                              subtitle: Text(
                                '${members.where((m) => m['division_id'] == d['id']).length} anggota',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                            ),
                          ),
                      ] else if (tab == 2) ...[
                        if (members.isEmpty)
                          const EmptyState(
                            'Anggota yang ditambahkan ke event akan muncul di sini.',
                            icon: Icons.group_add_outlined,
                          ),
                        for (final person in people)
                          Card(
                            child: ListTile(
                              title: Text(
                                viewUsers
                                        .where((u) => u['id'] == person.userId)
                                        .map((u) => u['name'])
                                        .firstOrNull ??
                                    'Pengguna',
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: AppSpacing.of(context).xs,
                                children: [
                                  Text(
                                    person.memberships
                                        .map((m) => divisionName(divisions, m))
                                        .join(' • '),
                                  ),
                                  Text(
                                    viewUsers
                                            .where(
                                              (u) => u['id'] == person.userId,
                                            )
                                            .map((u) => u['email'])
                                            .firstOrNull ??
                                        '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                              onTap: manager
                                  ? () => manageMembership(person, divisions)
                                  : null,
                              trailing: manager
                                  ? IconButton(
                                      tooltip: 'Kelola divisi anggota',
                                      icon: const Icon(
                                        Icons.manage_accounts_outlined,
                                      ),
                                      onPressed: () =>
                                          manageMembership(person, divisions),
                                    )
                                  : null,
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
      );
    },
  );
}
