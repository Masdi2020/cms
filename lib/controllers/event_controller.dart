import '../models/db_row.dart';
import '../models/page_data.dart';
import '../services/cms_service.dart';

class EventController {
  EventController(this._service, this.event);
  final CmsService _service;
  final DbRow event;

  void Function() watchData(void Function() onChange) => _service.watchData({
    'events',
    'divisions',
    'members',
    'tasks',
    'users',
  }, onChange);

  Future<EventData> load() async {
    final data = await Future.wait<List<DbRow>>([
      _service.rows('divisions', column: 'event_id', value: event['id']),
      _service.rows('members'),
      _service.rows('tasks'),
    ]);
    final divisions = data[0];
    final members = data[1];
    final tasks = data[2];
    final ids = divisions.map((d) => d['id']).toSet();
    final currentEvent = await _service.record('events', event['id']);
    final profile = await _service.profile();
    final users = await _service.rows('users');
    return (
      event: currentEvent,
      profile: profile,
      users: users,
      divisions: divisions,
      members: members.where((m) => ids.contains(m['division_id'])).toList(),
      tasks: tasks.where((t) => ids.contains(t['division_id'])).toList(),
    );
  }

  Future<void> saveEvent(DbRow values) async {
    await _service.save('events', values, event['id']);
    event.addAll(values);
  }

  Future<void> deleteEvent() => _service.remove('events', event['id']);
  Future<void> addDivision(DbRow values) =>
      _service.save('divisions', {'event_id': event['id'], ...values});
  Future<void> saveMember(DbRow values, [Object? id]) =>
      _service.save('members', {
        'division_id': int.parse(values['division_id']),
        'user_id': values['user_id'],
      }, id);
  Future<void> deleteMember(Object id) => _service.remove('members', id);
  Future<void> saveTask(DbRow values, [DbRow? task]) async {
    await _service.saveTask(
      {...values, 'division_id': int.parse(values['division_id'])},
      id: task?['id'],
      version: task?['version'],
    );
  }
}
