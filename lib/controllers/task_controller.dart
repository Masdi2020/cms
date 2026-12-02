import '../models/db_row.dart';
import '../models/page_data.dart';
import '../services/cms_service.dart';

import '../services/attachment_service.dart';

class TaskController {
  TaskController(this._service, this.task)
    : attachments = AttachmentService(_service);
  final CmsService _service;
  final DbRow task;
  final AttachmentService attachments;

  void Function() watchData(void Function() onChange) => _service.watchData({
    'events',
    'divisions',
    'members',
    'tasks',
    'users',
    'comments',
    'attachments',
  }, onChange);

  Future<TaskData> load() async {
    final data = await Future.wait<List<DbRow>>([
      _service.rows('attachments', column: 'task_id', value: task['id']),
      _service.rows('comments', column: 'task_id', value: task['id']),
    ]);
    final currentTask = await _service.record('tasks', task['id']);
    final division = await _service.record(
      'divisions',
      currentTask['division_id'],
    );
    final event = await _service.record('events', division['event_id']);
    final profile = await _service.profile();
    final users = await _service.rows('users');
    final files = data[0];
    final comments = data[1];
    return (
      task: currentTask,
      division: division,
      event: event,
      profile: profile,
      users: users,
      attachments: files,
      comments: comments,
    );
  }

  Future<void> saveTask(DbRow values, {int? version}) async {
    final saved = await _service.saveTask(
      values,
      id: task['id'],
      version: version ?? task['version'],
    );
    task.addAll(saved);
  }

  Future<List<DbRow>> members(Object divisionId) =>
      _service.rows('members', column: 'division_id', value: divisionId);
  Future<void> addComment(DbRow values) => _service.save('comments', {
    'task_id': task['id'],
    'user_id': _service.uid,
    ...values,
  });
  Future<void> deleteComment(Object id) => _service.remove('comments', id);
}
