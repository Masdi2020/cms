import 'package:rukun/models/record_unavailable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rukun/controllers/event_controller.dart';
import 'package:rukun/controllers/home_controller.dart';
import 'package:rukun/controllers/task_controller.dart';
import 'package:rukun/models/db_row.dart';
import 'package:rukun/models/form_field.dart';
import 'package:rukun/requests/attachment_request.dart';
import 'package:rukun/requests/record_request.dart';
import 'package:rukun/services/attachment_service.dart';
import 'package:rukun/services/cms_service.dart';
import 'package:rukun/ui/atoms/user_avatar.dart';
import 'package:rukun/ui/molecules/profile_detail.dart';
import 'package:rukun/ui/organisms/record_editor.dart';
import 'package:rukun/ui/organisms/user_card.dart';
import 'package:rukun/ui/theme/app_theme.dart';

class MemoryService implements CmsService {
  final tables = <String, List<DbRow>>{};
  final operations = <String>[];
  Object? saveError;
  Object? readError;
  bool cleanupFails = false;
  DbRow? saved;

  @override
  String get uid => 'user-1';

  @override
  Future<List<DbRow>> rows(
    String table, {
    String? column,
    Object? value,
  }) async {
    if (readError != null) throw readError!;
    return (tables[table] ?? [])
        .where((row) => column == null || row[column] == value)
        .toList();
  }

  @override
  Future<DbRow> profile() async => {'id': uid, 'role': 'admin'};

  @override
  Future<DbRow> record(String table, Object id) async {
    final result = await rows(table, column: 'id', value: id);
    if (result.isEmpty) throw const RecordUnavailable();
    return result.single;
  }

  final watchers = <void Function()>[];
  @override
  void Function() watchData(Set<String> tables, void Function() onChange) {
    watchers.add(onChange);
    return () => watchers.remove(onChange);
  }

  void emitChange() {
    for (final callback in List.of(watchers)) {
      callback();
    }
  }

  @override
  Future<void> save(String table, DbRow values, [Object? id]) async {
    if (saveError != null) throw saveError!;
    saved = values;
  }

  @override
  Future<DbRow> saveTask(DbRow values, {Object? id, int? version}) async {
    if (saveError != null) throw saveError!;
    saved = {...values, 'version': (version ?? 0) + 1};
    return saved!;
  }

  @override
  Future<void> uploadFile(
    String path,
    Uint8List bytes,
    String contentType,
  ) async {
    operations.add('upload:$path');
  }

  @override
  Future<void> saveAttachment(DbRow values) async {
    operations.add('save');
    if (saveError != null) throw saveError!;
    saved = values;
  }

  @override
  Future<void> removeFile(String path) async {
    operations.add('remove:$path');
    if (cleanupFails) throw StateError('Storage unavailable');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('requests keep field validation and only submit declared fields', () {
    expect(
      RecordRequest.validateField(
        const Field('email', 'Email', kind: 'email'),
        'bad',
      ),
      isNotNull,
    );
    expect(
      RecordRequest.validateField(
        const Field('url', 'URL', kind: 'url'),
        'javascript:alert(1)',
      ),
      isNotNull,
    );
    expect(
      RecordRequest.validateField(
        const Field('url', 'URL', kind: 'url'),
        'https://example.com',
      ),
      isNull,
    );
    expect(
      RecordRequest.validateField(
        const Field('password', 'Password', kind: 'password'),
        'short',
      ),
      isNotNull,
    );
    expect(
      RecordRequest.validateField(const Field('name', 'Name'), ' '),
      isNotNull,
    );
    expect(
      RecordRequest.validateField(
        const Field('phone', 'Phone', required: false),
        '',
      ),
      isNull,
    );
    expect(
      RecordRequest.prepare(
        const [Field('name', 'Name'), Field('phone', 'Phone')],
        {'name': ' Dimas ', 'phone': ' ', 'role': 'admin'},
      ),
      {'name': 'Dimas', 'phone': null},
    );
  });

  test('requests reject reversed dates and preserve deadline timezone', () {
    const dates = [Field('start_date', 'Start'), Field('end_date', 'End')];
    expect(
      () => RecordRequest.prepare(dates, {
        'start_date': '2026-12-20',
        'end_date': '2026-12-19',
      }),
      throwsFormatException,
    );
    expect(
      RecordRequest.prepare(
        const [Field('deadline', 'Deadline')],
        {'deadline': '2026-12-20T17:00:00+08:00'},
      )['deadline'],
      '2026-12-20T09:00:00.000Z',
    );
    expect(AttachmentRequest.validateSize(10 * 1024 * 1024), isNull);
    expect(AttachmentRequest.validateSize(10 * 1024 * 1024 + 1), isNotNull);
    expect(AttachmentRequest.contentType('PNG'), 'image/png');
    expect(() => AttachmentRequest.contentType('exe'), throwsFormatException);
  });

  test(
    'event controller excludes unrelated and unassigned membership rows',
    () async {
      final service = MemoryService();
      service.tables.addAll({
        'events': [
          {'id': 1},
        ],
        'divisions': [
          {'id': 2, 'event_id': 1},
          {'id': 3, 'event_id': 9},
        ],
        'members': [
          {'id': 1, 'division_id': 2},
          {'id': 2, 'division_id': 3},
          {'id': 3, 'division_id': null},
        ],
        'tasks': [
          {'id': 4, 'division_id': 2},
          {'id': 5, 'division_id': 3},
        ],
      });
      final controller = EventController(service, {'id': 1});
      final data = await controller.load();
      expect(data.members.map((m) => m['id']), [1]);
      expect(data.tasks.map((t) => t['id']), [4]);
      await controller.saveMember({'division_id': '2', 'user_id': 'user-1'});
      expect(service.saved, {'division_id': 2, 'user_id': 'user-1'});
    },
  );

  test(
    'controller failures retain original errors and do not mutate models',
    () async {
      final service = MemoryService();
      final error = StateError('Offline');
      service.readError = error;
      await expectLater(HomeController(service).load(), throwsA(same(error)));
      final task = <String, dynamic>{'id': 1, 'status': 'todo'};
      service.saveError = error;
      await expectLater(
        TaskController(service, task).saveTask({'status': 'done'}),
        throwsA(same(error)),
      );
      expect(task['status'], 'todo');
      service.saveError = null;
      await TaskController(service, task).saveTask({'status': 'done'});
      expect(task['status'], 'done');
    },
  );

  test(
    'failed file upload removes new upload and preserves original file',
    () async {
      final service = MemoryService();
      service.tables['attachments'] = [
        {'task_id': 1, 'type': 'file', 'file_path': '1/old.pdf'},
      ];
      const error = PostgrestException(message: 'Task deleted', code: '23503');
      service.saveError = error;
      await expectLater(
        AttachmentService(service).upload(1, 'new.pdf', 'pdf', Uint8List(1)),
        throwsA(same(error)),
      );
      final uploaded = service.operations.first.substring('upload:'.length);
      expect(service.operations, [
        'upload:$uploaded',
        'save',
        'remove:$uploaded',
      ]);
      expect(service.operations, isNot(contains('remove:1/old.pdf')));
    },
  );

  test('successful file upload preserves previous attachments', () async {
    final service = MemoryService();
    service.tables['attachments'] = [
      {'task_id': 1, 'type': 'file', 'file_path': '1/old.pdf'},
    ];
    service.cleanupFails = true;
    await AttachmentService(service).upload(1, 'new.png', 'png', Uint8List(1));
    expect(service.operations[1], 'save');
    expect(service.operations, isNot(contains('remove:1/old.pdf')));
    expect(service.saved!['file_name'], 'new.png');
    expect(service.saved!['uploaded_by'], 'user-1');
  });

  testWidgets('user card keeps avatar and menu centered and calls actions', (
    tester,
  ) async {
    var edited = false;
    var deleted = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: Scaffold(
          body: ListView(
            children: [
              UserCard(
                user: {
                  'name': 'Dimas',
                  'username': 'masdi',
                  'email': 'test@example.com',
                  'role': 'user',
                },
                onEdit: () => edited = true,
                onDelete: () => deleted = true,
              ),
            ],
          ),
        ),
      ),
    );
    final center = tester.getCenter(find.byType(ListTile)).dy;
    expect(tester.getCenter(find.byType(UserAvatar)).dy, closeTo(center, 1));
    expect(
      tester.getCenter(find.byType(PopupMenuButton<String>)).dy,
      closeTo(center, 1),
    );
    await tester.tap(find.text('Dimas'));
    expect(edited, isTrue);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus pengguna'));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);
  });

  testWidgets('task tiles inherit centered icons from the shared theme', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: Scaffold(
          body: ListView(
            children: [
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                  leading: const CircleAvatar(
                    child: Icon(Icons.checklist_outlined),
                  ),
                  title: const Text('Koordinasi pengisi acara'),
                  subtitle: const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Sedang dikerjakan • Tinggi\nPIC: Dimas • 07/12/2026',
                    ),
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit tugas')),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final center = tester.getCenter(find.byType(ListTile)).dy;
    expect(tester.getCenter(find.byType(CircleAvatar)).dy, closeTo(center, 1));
    expect(
      tester.getCenter(find.byType(PopupMenuButton<String>)).dy,
      closeTo(center, 1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile icons stay centered beside multiline details', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileDetail(
            icon: Icons.mail_outline,
            label: 'Email',
            value: 'test@example.com',
          ),
        ),
      ),
    );
    expect(
      tester.getCenter(find.byIcon(Icons.mail_outline)).dy,
      closeTo(tester.getCenter(find.byType(Row)).dy, 1),
    );
  });

  testWidgets('record editor validates before invoking save', (tester) async {
    DbRow? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => editRecord(
                context,
                title: 'Edit',
                fields: const [Field('name', 'Nama')],
                save: (row) async {
                  saved = row;
                },
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(saved, isNull);
    expect(find.text('Nama wajib diisi'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), ' Dimas ');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(saved, {'name': 'Dimas'});
  });
}
