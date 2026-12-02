import '../templates/realtime_reload.dart';
import '../templates/action_hero.dart';
import '../templates/measured_action.dart';
import '../atoms/task_priority_badge.dart';
import '../atoms/task_status_badge.dart';
import '../templates/responsive_grid.dart';
import '../theme/app_spacing.dart';
import '../../controllers/division_controller.dart';
import '../molecules/summary_card.dart';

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

import 'task_page.dart';

class DivisionDetailPage extends StatefulWidget {
  const DivisionDetailPage({
    super.key,
    required this.service,
    required this.event,
    required this.division,
    required this.profile,
    required this.users,
  });

  final CmsService service;
  final DbRow event;
  final DbRow division;
  final DbRow profile;
  final List<DbRow> users;

  @override
  State<DivisionDetailPage> createState() => _DivisionDetailPageState();
}

class _DivisionDetailPageState extends State<DivisionDetailPage>
    with WidgetsBindingObserver, RealtimeReload {
  double actionHeight = 0;
  DbRow get viewDivision => current?.division ?? widget.division;
  DbRow get viewEvent => current?.event ?? widget.event;
  DbRow get viewProfile => current?.profile ?? widget.profile;
  List<DbRow> get viewUsers => current?.users ?? widget.users;
  DivisionData? current;
  late Future<DivisionData> future;
  void Function()? stopWatchingTasks;
  CmsService get service => widget.service;
  late final controller = DivisionController(service, viewDivision);
  bool get manager =>
      viewProfile['role'] == 'admin' ||
      viewEvent['ketua_panitia_id'] == service.uid;
  bool get coordinator => viewDivision['coordinator_id'] == service.uid;
  bool get canEditDivision => manager || coordinator;

  @override
  void initState() {
    super.initState();
    future = _load()..ignore();
    stopWatchingTasks = controller.watchData(() {
      if (mounted) reload();
    });
  }

  @override
  void dispose() {
    stopWatchingTasks?.call();
    super.dispose();
  }

  Future<DivisionData> _load() => controller.load();

  @override
  void reload() {
    setState(() {
      future = _load()..ignore();
    });
  }

  Future<void> editDivision() async {
    final result = await editRecord(
      context,
      title: 'Edit divisi',
      initial: viewDivision,
      fields: [
        const Field('name', 'Nama divisi'),
        if (manager)
          Field(
            'coordinator_id',
            'Koordinator divisi',
            required: false,
            options: {for (final user in viewUsers) user['id']: user['name']},
          ),
      ],
      save: (values) async {
        await controller.saveDivision(values);
      },
    );
    if (result == true && mounted) {
      reload();
    }
  }

  Future<void> deleteDivision() async {
    if (!await confirmDelete(context, viewDivision['name'])) return;
    try {
      await controller.deleteDivision();
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) notifyError(context, error);
    }
  }

  Future<void> editTask(List<DbRow> members, [DbRow? task]) async {
    final memberIds = members.map((member) => member['user_id']).toSet();
    final result = await editRecord(
      context,
      title: task == null ? 'Buat tugas' : 'Edit tugas',
      initial: task,
      fields: [
        const Field('title', 'Judul tugas'),
        const Field('description', 'Deskripsi', required: false, lines: 3),
        Field(
          'assigned_to',
          'PIC',
          required: false,
          options: {
            for (final user in viewUsers.where(
              (user) => memberIds.contains(user['id']),
            ))
              user['id']: user['name'],
          },
        ),
        const Field('deadline', 'Deadline', kind: 'datetime', required: false),
        const Field('priority', 'Prioritas', options: priorityLabels),
        const Field('status', 'Status', options: statusLabels),
      ],
      save: (values) => controller.saveTask(values, task),
    );
    if (result == true) reload();
  }

  Future<void> deleteTask(DbRow task) async {
    if (!await confirmDelete(context, task['title'])) return;
    try {
      await controller.deleteTask(task);
      reload();
    } catch (error) {
      if (mounted) notifyError(context, error);
    }
  }

  String userName(Object? id) =>
      viewUsers
          .where((user) => user['id'] == id)
          .map((user) => user['name'] as String)
          .firstOrNull ??
      'Belum ditentukan';

  @override
  Widget build(BuildContext context) => FutureBuilder<DivisionData>(
    future: future,
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return snapshot.hasError
            ? Scaffold(
                appBar: AppBar(),
                body: LoadError(snapshot.error!, reload),
              )
            : const Scaffold(body: LoadingState());
      }

      final members = snapshot.data!.members;
      final tasks = snapshot.data!.tasks;

      current = snapshot.data;
      return Scaffold(
        appBar: AppBar(
          title: Text(
            viewDivision['name'],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            PopupMenuButton<String>(
              onSelected: (action) {
                if (action == 'edit') editDivision();
                if (action == 'delete') deleteDivision();
                if (action == 'refresh') reload();
              },
              itemBuilder: (_) => [
                if (canEditDivision)
                  const PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit divisi'),
                  ),
                if (manager)
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Hapus divisi'),
                  ),
                const PopupMenuItem(
                  value: 'refresh',
                  child: Text('Muat ulang'),
                ),
              ],
            ),
          ],
        ),
        floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
        floatingActionButton: SizedBox(
          child: manager
              ? MeasuredAction(
                  onHeightChanged: (height) =>
                      setState(() => actionHeight = height),
                  child: ActionHero(
                    tag: 'event-action-${viewEvent['id']}',
                    child: FloatingActionButton.extended(
                      heroTag: null,
                      onPressed: () async {
                        final data = await future;
                        if (mounted) await editTask(data.members);
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah tugas'),
                    ),
                  ),
                )
              : null,
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            reload();
            await future;
          },
          child: ResponsiveContent(
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.of(context)
                  .pageWithAction(manager ? actionHeight : 0),
              children: [
                Text(
                  viewEvent['title'],
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: AppSpacing.of(context).xl),
                ResponsiveGrid(
                  minItemWidth: 150,
                  children: [
                    SummaryCard(
                      label: 'Anggota',
                      value: members.length,
                      icon: Icons.people_outline,
                    ),
                    SummaryCard(
                      label: 'Tugas',
                      value: tasks.length,
                      icon: Icons.checklist_outlined,
                    ),
                  ],
                ),
                SizedBox(height: AppSpacing.of(context).section),
                Text(
                  'Tugas divisi',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: AppSpacing.of(context).sm),
                if (tasks.isEmpty)
                  const EmptyState(
                    'Buat tugas pertama untuk mulai mengatur pekerjaan divisi.',
                    icon: Icons.add_task_outlined,
                  ),
                for (final task in tasks)
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: EdgeInsets.fromLTRB(
                        AppSpacing.of(context).lg,
                        AppSpacing.of(context).sm,
                        AppSpacing.of(context).sm,
                        AppSpacing.of(context).sm,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .primaryContainer,
                        child: Icon(
                          Icons.checklist_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      title: Text(
                        task['title'],
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Padding(
                        padding: EdgeInsets.only(
                          top: AppSpacing.of(context).sm,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpacing.of(context).xs,
                          children: [
                            Wrap(
                              spacing: AppSpacing.of(context).sm,
                              runSpacing: AppSpacing.of(context).xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                TaskStatusBadge(status: task['status']),
                                TaskPriorityBadge(priority: task['priority']),
                              ],
                            ),
                            Text(
                              'PIC: ${userName(task['assigned_to'])} • ${dateLabel(task['deadline'])}',
                            ),
                          ],
                        ),
                      ),
                      isThreeLine: true,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TaskPage(
                              service: service,
                              task: task,
                              users: viewUsers,
                              manager: manager,
                            ),
                          ),
                        );
                        if (mounted) reload();
                      },
                      trailing: manager
                          ? PopupMenuButton<String>(
                              onSelected: (action) {
                                if (action == 'edit') editTask(members, task);
                                if (action == 'delete') deleteTask(task);
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit tugas'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Hapus tugas'),
                                ),
                              ],
                            )
                          : const Icon(Icons.chevron_right),
                    ),
                  ),
                SizedBox(height: AppSpacing.of(context).section),
                Text(
                  'Anggota divisi',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: AppSpacing.of(context).sm),
                if (members.isEmpty)
                  const EmptyState(
                    'Anggota yang ditugaskan ke divisi ini akan tampil di sini.',
                    icon: Icons.group_add_outlined,
                  ),
                for (final member in members)
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .secondaryContainer,
                        child: Icon(
                          Icons.person_outline,
                          color: Theme.of(context)
                              .colorScheme
                              .onSecondaryContainer,
                        ),
                      ),
                      title: Text(userName(member['user_id'])),
                      subtitle: Text(
                        viewUsers
                                .where(
                                  (user) => user['id'] == member['user_id'],
                                )
                                .map((user) => user['email'] as String)
                                .firstOrNull ??
                            '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
