import '../models/db_row.dart';
import '../models/page_data.dart';
import '../services/cms_service.dart';

class HomeController {
  HomeController(this._service);
  final CmsService _service;

  void Function() watchData(void Function() onChange) =>
      _service.watchData({'users', 'events', 'members', 'divisions'}, onChange);

  Future<HomeData> load() async {
    final data = await Future.wait<dynamic>([
      _service.profile(),
      _service.rows('events'),
      _service.rows('users'),
    ]);
    final profile = data[0] as DbRow;
    final events = data[1] as List<DbRow>;
    final users = data[2] as List<DbRow>;
    return (profile: profile, events: events, users: users);
  }

  Future<void> logout() => _service.logout();

  Future<void> saveEvent(DbRow values, [Object? id]) =>
      _service.save('events', values, id);
  Future<void> saveProfile(DbRow values) =>
      _service.save('users', values, _service.uid);
  Future<void> saveUser(DbRow values, [Object? id]) => _service.manageUser({
    'action': id == null ? 'create' : 'update',
    'id': id,
    ...values,
  });
  Future<void> deleteUser(Object id) =>
      _service.manageUser({'action': 'delete', 'id': id});
}
