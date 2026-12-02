import '../models/db_row.dart';
import '../models/form_field.dart';

class RecordRequest {
  static String? validateField(Field field, String? v) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) {
      return field.required ? '${field.label} wajib diisi' : null;
    }
    if (field.kind == 'email' &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) {
      return 'Email tidak valid';
    }
    if (field.kind == 'password' && text.length < 8) {
      return 'Gunakan minimal 8 karakter';
    }
    if (field.kind == 'url') {
      final uri = Uri.tryParse(text);
      if (uri == null ||
          !['http', 'https'].contains(uri.scheme) ||
          uri.host.isEmpty) {
        return 'Masukkan URL http/https yang valid';
      }
    }
    return null;
  }

  static DbRow prepare(List<Field> fields, DbRow input) {
    final row = <String, dynamic>{};
    for (final field in fields) {
      final value = input[field.key]?.toString().trim();
      row[field.key] = value == null || value.isEmpty ? null : value;
    }
    if (row['start_date'] != null &&
        row['end_date'] != null &&
        DateTime.parse(row['end_date'])
            .isBefore(DateTime.parse(row['start_date']))) {
      throw const FormatException(
        'Tanggal selesai tidak boleh sebelum tanggal mulai.',
      );
    }
    if (row['deadline'] != null) {
      row['deadline'] = DateTime.parse(row['deadline'])
          .toUtc()
          .toIso8601String();
    }
    return row;
  }
}
