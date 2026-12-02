import '../models/db_row.dart';

double taskProgress(List<DbRow> tasks) => tasks.isEmpty
    ? 0
    : tasks.where((t) => t['status'] == 'done').length / tasks.length;
String dateLabel(Object? value) {
  final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  if (date == null) return 'Belum ditentukan';
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
