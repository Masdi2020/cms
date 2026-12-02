import 'db_row.dart';

typedef HomeData = ({DbRow profile, List<DbRow> events, List<DbRow> users});
typedef EventData = ({
  DbRow event,
  DbRow profile,
  List<DbRow> users,
  List<DbRow> divisions,
  List<DbRow> members,
  List<DbRow> tasks,
});
typedef DivisionData = ({
  DbRow division,
  DbRow event,
  DbRow profile,
  List<DbRow> users,
  List<DbRow> members,
  List<DbRow> tasks,
});
typedef TaskData = ({
  DbRow task,
  DbRow division,
  DbRow event,
  DbRow profile,
  List<DbRow> users,
  List<DbRow> attachments,
  List<DbRow> comments,
});
