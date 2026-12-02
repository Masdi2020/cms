import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:rukun/models/db_row.dart';
import 'package:rukun/models/task_conflict.dart';
import 'package:rukun/controllers/task_controller.dart';
import 'package:rukun/services/attachment_service.dart';
import 'package:rukun/utils/error_message.dart';

import 'refactor_test.dart' show MemoryService;

class VersionedService extends MemoryService {
  DbRow row = {'id': 1, 'version': 1, 'status': 'todo'};
  @override
  Future<DbRow> saveTask(DbRow values, {Object? id, int? version}) async {
    if (version != row['version']) throw const TaskConflict();
    row = {...row, ...values, 'version': version! + 1};
    return Map.of(row);
  }
}

void main() {
  test(
    'second editor cannot overwrite first editor and retains draft model',
    () async {
      final service = VersionedService();
      final first = TaskController(service, Map.of(service.row));
      final second = TaskController(service, Map.of(service.row));
      await first.saveTask({'status': 'in_progress'});
      await expectLater(
        second.saveTask({'status': 'done'}),
        throwsA(isA<TaskConflict>()),
      );
      expect(service.row['status'], 'in_progress');
      expect(second.task['status'], 'todo');
      expect(first.task['version'], 2);
      expect(
        errorMessage(const TaskConflict()),
        contains('Tugas sudah berubah'),
      );
    },
  );
  test(
    'uncertain network result never deletes a possibly committed upload',
    () async {
      final service = MemoryService()..saveError = StateError('Timeout');
      await expectLater(
        AttachmentService(service).upload(1, 'a.pdf', 'pdf', Uint8List(1)),
        throwsStateError,
      );
      expect(
        service.operations.where((op) => op.startsWith('remove:')),
        isEmpty,
      );
    },
  );
  test('failed cleanup is reported instead of silently ignored', () async {
    final service = MemoryService()
      ..saveError = const PostgrestException(
        message: 'Task deleted',
        code: '23503',
      )
      ..cleanupFails = true;
    await expectLater(
      AttachmentService(service).upload(1, 'a.pdf', 'pdf', Uint8List(1)),
      throwsA(isA<AttachmentCleanupFailure>()),
    );
  });
}
