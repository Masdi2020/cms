import 'db_row.dart';

class EventMember {
  EventMember(this.userId);
  final String userId;
  final List<DbRow> memberships = [];

  static List<EventMember> group(List<DbRow> memberships) {
    final users = <String, EventMember>{};
    for (final membership in memberships) {
      final userId = membership['user_id'] as String;
      (users[userId] ??= EventMember(userId)).memberships.add(membership);
    }
    return users.values.toList();
  }
}
