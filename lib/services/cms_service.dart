import '../models/record_unavailable.dart';

import 'dart:async';

import '../models/task_conflict.dart';

import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/db_row.dart';

class CmsService {
  CmsService(this._client);
  final SupabaseClient _client;
  String get uid => _client.auth.currentUser!.id;
  Future<List<DbRow>> rows(
    String table, {
    String? column,
    Object? value,
  }) async {
    var query = _client.from(table).select();
    if (column != null && value != null) query = query.eq(column, value);
    return await query.order('id');
  }

  Future<DbRow> record(String table, Object id) async {
    final result = await rows(table, column: 'id', value: id);
    if (result.isEmpty) throw const RecordUnavailable();
    return result.single;
  }

  Future<void> save(String table, DbRow values, [Object? id]) async {
    if (id == null) {
      await _client.from(table).insert(values);
    } else {
      await _client.from(table).update(values).eq('id', id);
    }
  }

  Future<DbRow> saveTask(DbRow values, {Object? id, int? version}) async {
    if (id == null) {
      return await _client.from('tasks').insert(values).select().single();
    }
    if (version == null) throw const TaskConflict();
    final row = await _client
        .from('tasks')
        .update({...values, 'version': version + 1})
        .eq('id', id)
        .eq('version', version)
        .select()
        .maybeSingle();
    if (row == null) throw const TaskConflict();
    return row;
  }

  Future<void> deleteTask(Object id, int? version) async {
    if (version == null) throw const TaskConflict();
    final row = await _client
        .from('tasks')
        .delete()
        .eq('id', id)
        .eq('version', version)
        .select('id')
        .maybeSingle();
    if (row == null) throw const TaskConflict();
  }

  Future<void> remove(String table, Object id) async =>
      await _client.from(table).delete().eq('id', id);
  Future<DbRow> profile() =>
      _client.from('users').select().eq('id', uid).single();

  Future<void> logout() => _client.auth.signOut();

  Future<void> manageUser(DbRow values) async {
    final response = await _client.functions.invoke(
      'manage-users',
      body: values,
    );
    if (response.status >= 400) throw Exception('Pengelolaan pengguna gagal');
  }

  Future<void> saveAttachment(DbRow values) async =>
      await _client.from('attachments').insert(values);

  Future<void> uploadFile(
    String path,
    Uint8List bytes,
    String contentType,
  ) async => await _client.storage
      .from('task-attachments')
      .uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(contentType: contentType),
      );

  Future<void> removeFile(String path) async =>
      await _client.storage.from('task-attachments').remove([path]);

  Future<String> signedFileUrl(String path) =>
      _client.storage.from('task-attachments').createSignedUrl(path, 300);

  static int _watchId = 0;

  void Function() watchData(Set<String> tables, void Function() onChange) {
    var active = true;
    Timer? pending;
    void changed() {
      pending?.cancel();
      pending = Timer(const Duration(milliseconds: 120), () {
        if (active) onChange();
      });
    }

    final channel = _client.channel('cms-${++_watchId}');
    for (final table in tables) {
      // Unfiltered events also cover deletions and moves out of a division.
      // Reloaded data remains restricted by RLS.
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => changed(),
      );
    }
    channel.subscribe((status, error) {
      if (status == RealtimeSubscribeStatus.subscribed) changed();
    });
    return () {
      active = false;
      pending?.cancel();
      _client.removeChannel(channel);
    };
  }
}
