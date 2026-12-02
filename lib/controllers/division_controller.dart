import '../models/db_row.dart';
import '../models/page_data.dart';
import '../services/cms_service.dart';

class DivisionController {
  DivisionController(this._service, this.division);
  final CmsService _service;
  final DbRow division;

  void Function() watchData(void Function() onChange) => _service.watchData({
    'events',
    'divisions',
    'members',
    'tasks',
    'users',
  }, onChange);

  Future<DivisionData> load() async {
    final data = await Future.wait<List<DbRow>>([
      _service.rows('members', column: 'division_id', value: division['id']),
      _service.rows('tasks', column: 'division_id', value: division['id']),
    ]);
    final members = data[0];
    final tasks = data[1];
    final currentDivision = await _service.record('divisions', division['id']);
    final event = await _service.record('events', currentDivision['event_id']);
    final profile = await _service.profile();
    final users = await _service.rows('users');
    return (
      division: currentDivision,
      event: event,
      profile: profile,
      users: users,
      members: members,
      tasks: tasks,
    );
  }

  Future<void> saveDivision(DbRow values) async {
    await _service.save('divisions', values, division['id']);
    division.addAll(values);
  }

  Future<void> deleteDivision() => _service.remove('divisions', division['id']);
  Future<void> saveTask(DbRow values, [DbRow? task]) async {
    await _service.saveTask(
      {'division_id': division['id'], ...values},
      id: task?['id'],
      version: task?['version'],
    );
  }

  Future<void> deleteTask(DbRow task) =>
      _service.deleteTask(task['id'], task['version']);
}
