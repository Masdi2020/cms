import '../templates/realtime_reload.dart';
import '../atoms/task_priority_badge.dart';
import '../atoms/task_status_badge.dart';
import '../theme/app_spacing.dart';
import '../../controllers/task_controller.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../requests/attachment_request.dart';

import 'package:url_launcher/url_launcher.dart';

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

class TaskPage extends StatefulWidget {
  const TaskPage({
    super.key,
    required this.service,
    required this.task,
    required this.users,
    required this.manager,
  });
  final CmsService service;
  final DbRow task;
  final List<DbRow> users;
  final bool manager;
  @override
  State<TaskPage> createState() => _TaskPageState();
}

class _TaskPageState extends State<TaskPage>
    with WidgetsBindingObserver, RealtimeReload {
  DbRow get viewTask => current?.task ?? widget.task;
  List<DbRow> get viewUsers => current?.users ?? widget.users;
  TaskData? current;
  late Future<TaskData> future;
  bool busy = false;
  late final void Function() stopWatching;
  CmsService get service => widget.service;
  late final controller = TaskController(service, viewTask);
  bool get manager => current == null
      ? widget.manager
      : current!.profile['role'] == 'admin' ||
            current!.event['ketua_panitia_id'] == service.uid;
  bool get assignee => viewTask['assigned_to'] == service.uid;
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

  Future<TaskData> _load() => controller.load();

  @override
  void reload() {
    setState(() {
      future = _load()..ignore();
    });
  }

  Future<void> changeStatus(String value) async {
    try {
      await controller.saveTask({
        'status': value,
      }, version: viewTask['version']);
      if (mounted) reload();
    } catch (e) {
      if (mounted) notifyError(context, e);
    }
  }

  Future<void> addLink() async {
    final result = await editRecord(
      context,
      title: 'Lampiran tautan',
      fields: const [Field('url', 'URL lampiran', kind: 'url')],
      save: (v) => controller.attachments.saveLink(viewTask['id'], v['url']),
    );
    if (result == true) reload();
  }

  Future<void> upload() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (file == null) return;
    if (AttachmentRequest.validateSize(await file.length() ?? 0) != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ukuran file maksimal 10 MB.')),
        );
      }
      return;
    }
    setState(() => busy = true);
    try {
      await controller.attachments.upload(
        viewTask['id'],
        file.name,
        file.extension,
        await file.xFile.readAsBytes(),
      );
      if (mounted) reload();
    } catch (e) {
      if (mounted) notifyError(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> openAttachment(DbRow attachment) async {
    try {
      final value = await controller.attachments.url(attachment);
      if (!await launchUrl(
        Uri.parse(value),
        mode: LaunchMode.externalApplication,
      )) {
        throw Exception('Tidak dapat membuka lampiran');
      }
    } catch (e) {
      if (mounted) notifyError(context, e);
    }
  }

  Future<void> addComment() async {
    final result = await editRecord(
      context,
      title: 'Tambah komentar',
      fields: const [Field('comment', 'Komentar', lines: 3)],
      save: controller.addComment,
    );
    if (result == true) reload();
  }

  Future<void> editTask() async {
    final version = viewTask['version'] as int?;
    try {
      final members = await controller.members(viewTask['division_id']);
      final memberIds = members.map((member) => member['user_id']).toSet();
      if (!mounted) return;
      final result = await editRecord(
        context,
        title: 'Edit tugas',
        initial: viewTask,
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
          const Field(
            'deadline',
            'Deadline',
            kind: 'datetime',
            required: false,
          ),
          const Field('priority', 'Prioritas', options: priorityLabels),
          const Field('status', 'Status', options: statusLabels),
        ],
        save: (values) async {
          await controller.saveTask(values, version: version);
        },
      );
      if (result == true && mounted) reload();
    } catch (e) {
      if (mounted) notifyError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<TaskData>(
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
      final attachments = snapshot.data!.attachments;
      final comments = snapshot.data!.comments;

      current = snapshot.data;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Detail tugas'),
          actions: [
            if (manager)
              IconButton(
                tooltip: 'Edit tugas',
                onPressed: editTask,
                icon: const Icon(Icons.edit_outlined),
              ),
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: reload,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            reload();
            await future;
          },
          child: ResponsiveContent(
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.of(context).pagePadding,
              children: [
                Text(
                  viewTask['title'],
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: AppSpacing.of(context).sm),
                Text(
                  (viewTask['description'] as String?)?.isNotEmpty ?? false
                      ? viewTask['description']
                      : 'Belum ada deskripsi untuk tugas ini.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                SizedBox(height: AppSpacing.of(context).xl),
                Wrap(
                  spacing: AppSpacing.of(context).sm,
                  runSpacing: AppSpacing.of(context).sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TaskPriorityBadge(priority: viewTask['priority']),
                    Chip(
                      avatar: const Icon(
                        Icons.calendar_month_outlined,
                        size: 18,
                      ),
                      label: Text(
                        'Deadline ${dateLabel(viewTask['deadline'])}',
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppSpacing.of(context).sm),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Penanggung jawab',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        SizedBox(height: AppSpacing.of(context).xs),
                        Text(
                          viewUsers
                                  .where(
                                    (u) => u['id'] == viewTask['assigned_to'],
                                  )
                                  .map((u) => u['name'])
                                  .firstOrNull ??
                              'Belum ditetapkan',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        SizedBox(height: AppSpacing.of(context).lg),
                        if (manager || assignee) ...[
                          TaskStatusBadge(status: viewTask['status']),
                          SizedBox(height: AppSpacing.of(context).sm),
                          Text(
                            'Perbarui status',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                          SizedBox(height: AppSpacing.of(context).sm),
                          DropdownButtonFormField<String>(
                            initialValue: viewTask['status'],
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.track_changes_outlined),
                            ),
                            items: statusLabels.entries
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e.key,
                                    child: Text(e.value),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) changeStatus(v);
                            },
                          ),
                        ] else ...[
                          Text(
                            'Status',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                          SizedBox(height: AppSpacing.of(context).sm),
                          TaskStatusBadge(status: viewTask['status']),
                        ],
                      ],
                    ),
                  ),
                ),
                SizedBox(height: AppSpacing.of(context).xxl),
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.of(context).lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                            child: Text(
                              'Lampiran',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (attachments.isNotEmpty)
                            Text(
                              '${attachments.length}',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                        ],
                      ),
                      if (attachments.isEmpty)
                        const EmptyState(
                          'Dokumen atau tautan pendukung akan muncul di sini.',
                          icon: Icons.attach_file_outlined,
                        ),
                      for (final a in attachments)
                        Card(
                          child: ListTile(
                            leading: Icon(
                              a['type'] == 'file'
                                  ? Icons.insert_drive_file_outlined
                                  : Icons.link,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            title: Text(
                              a['file_name'] ?? a['url'] ?? '',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: const Text('Ketuk untuk membuka'),
                            onTap: () => openAttachment(a),
                            trailing: manager || assignee
                                ? IconButton(
                                    tooltip: 'Hapus lampiran',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () async {
                                      if (!await confirmDelete(
                                        context,
                                        'lampiran',
                                      )) {
                                        return;
                                      }
                                      try {
                                        await controller.attachments.remove(a);
                                        reload();
                                      } catch (e) {
                                        if (context.mounted) {
                                          notifyError(context, e);
                                        }
                                      }
                                    },
                                  )
                                : const Icon(Icons.open_in_new),
                          ),
                        ),
                      if (manager || assignee)
                        Wrap(
                          spacing: AppSpacing.of(context).sm,
                          runSpacing: AppSpacing.of(context).sm,
                          children: [
                            OutlinedButton.icon(
                              onPressed: busy ? null : upload,
                              icon: const Icon(Icons.upload_file),
                              label: const Text('Pilih file (maks. 10 MB)'),
                            ),
                            OutlinedButton.icon(
                              onPressed: busy ? null : addLink,
                              icon: const Icon(Icons.link),
                              label: const Text('Tambah tautan'),
                            ),
                          ],
                        ),
                      if (busy)
                        Padding(
                          padding: EdgeInsets.only(
                            top: AppSpacing.of(context).md,
                          ),
                          child: LinearProgressIndicator(),
                        ),
                    ],
                  ),
                ),
                ),
                SizedBox(height: AppSpacing.of(context).xxl),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Komentar',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: addComment,
                      icon: const Icon(Icons.add_comment_outlined),
                      label: const Text('Tulis komentar'),
                    ),
                  ],
                ),
                SizedBox(height: AppSpacing.of(context).md),
                if (comments.isEmpty)
                  const EmptyState(
                    'Mulai diskusi dengan menambahkan komentar.',
                    icon: Icons.chat_bubble_outline,
                  ),
                for (final c in comments)
                  Card(
                    child: ListTile(
                      title: Text(
                        viewUsers
                                .where((u) => u['id'] == c['user_id'])
                                .map((u) => u['name'])
                                .firstOrNull ??
                            'Pengguna',
                      ),
                      subtitle: Text(
                        '${c['comment']}\n${dateLabel(c['created_at'])}',
                      ),
                      trailing: c['user_id'] == service.uid || manager
                          ? IconButton(
                              tooltip: 'Hapus komentar',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                if (!await confirmDelete(context, 'komentar')) {
                                  return;
                                }
                                try {
                                  await controller.deleteComment(c['id']);
                                  reload();
                                } catch (e) {
                                  if (context.mounted) notifyError(context, e);
                                }
                              },
                            )
                          : null,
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
