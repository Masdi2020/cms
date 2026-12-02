import '../models/record_unavailable.dart';
import '../services/attachment_service.dart';
import '../models/task_conflict.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

String errorMessage(Object error) {
  if (error is RecordUnavailable) {
    return 'Data sudah dihapus atau Anda tidak lagi memiliki akses. Kembali ke halaman sebelumnya.';
  }
  if (error is TaskConflict ||
      (error is PostgrestException && error.code == '40001')) {
    return 'Tugas sudah berubah atau tidak tersedia. Tutup form, muat ulang tugas, lalu periksa perubahan sebelum menyimpan kembali.';
  }
  if (error is AttachmentCleanupFailure) {
    return 'Lampiran gagal disimpan dan file unggahan belum berhasil dibersihkan. Hubungi pengelola untuk membersihkan file tersebut.';
  }
  if (error is AuthException) {
    return 'Login gagal. Periksa email dan kata sandi Anda.';
  }
  if (error is FunctionException) {
    if (error.status == 0) {
      return 'Tidak dapat terhubung ke layanan pengelolaan pengguna. Periksa koneksi Anda.';
    }
    final details = error.details;
    final code = details is Map ? details['code']?.toString() : null;
    switch (code) {
      case 'server_config_missing':
      case 'admin_lookup_failed':
        return 'Konfigurasi Edge Function belum lengkap. Periksa secret SUPABASE_SERVICE_ROLE_KEY di Supabase.';
      case 'auth_required':
        return 'Sesi login sudah berakhir. Silakan masuk kembali.';
      case 'admin_required':
        return 'Hanya administrator yang dapat mengelola pengguna.';
    }
    final message = details is Map ? details['error']?.toString() : null;
    if (message != null && message.isNotEmpty) {
      return 'Pengelolaan pengguna gagal: $message';
    }
    return 'Pengelolaan pengguna gagal (HTTP ${error.status}).';
  }
  if (error is PostgrestException) {
    if (error.code == '23505') {
      return 'Data sudah terdaftar. Gunakan data yang berbeda.';
    }
    if (error.code == '42501') {
      final table = RegExp(
        r'permission denied for table ([a-zA-Z_][a-zA-Z_0-9]*)',
      ).firstMatch(error.message)?.group(1);
      if (table != null) {
        return 'Akses database ke tabel $table belum diberikan. Hubungi pengelola Supabase.';
      }
      return 'Anda tidak memiliki izin untuk tindakan ini.';
    }
    if (error.code == 'PGRST205' || error.code == '42P01') {
      return 'Database belum siap. Jalankan migrasi Supabase pada panduan setup.';
    }
    return 'Data gagal disimpan atau dimuat: ${error.message}';
  }
  return 'Permintaan gagal. Periksa koneksi Anda lalu coba kembali.';
}
