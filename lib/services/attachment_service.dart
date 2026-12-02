import 'package:supabase_flutter/supabase_flutter.dart';

import 'dart:math';
import 'dart:typed_data';

import '../models/db_row.dart';
import '../requests/attachment_request.dart';
import 'cms_service.dart';

class AttachmentService {
  AttachmentService(this._service);
  final CmsService _service;

  Future<void> saveLink(Object taskId, String url) async {
    await _service.saveAttachment({
      'task_id': taskId,
      'uploaded_by': _service.uid,
      'type': 'link',
      'url': url,
      'file_name': null,
      'file_path': null,
    });
  }

  Future<void> upload(
    Object taskId,
    String name,
    String? extension,
    Uint8List bytes,
  ) async {
    final sizeError = AttachmentRequest.validateSize(bytes.length);
    if (sizeError != null) throw FormatException(sizeError);
    final contentType = AttachmentRequest.contentType(extension);
    final path =
        '$taskId/${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(1 << 32)}_${_service.uid}.${extension!.toLowerCase()}';
    var uploaded = false;
    try {
      await _service.uploadFile(path, bytes, contentType);
      uploaded = true;
      await _service.saveAttachment({
        'task_id': taskId,
        'uploaded_by': _service.uid,
        'type': 'file',
        'file_name': name,
        'file_path': path,
        'url': null,
      });
    } catch (error) {
      // Only a definite database rejection makes removing the upload safe.
      // A network timeout can happen after the attachment was committed.
      if (uploaded &&
          error is PostgrestException &&
          {'23503', '23514', '42501', 'P0001'}.contains(error.code)) {
        try {
          await _service.removeFile(path);
        } catch (_) {
          throw const AttachmentCleanupFailure();
        }
      }
      rethrow;
    }
  }

  Future<String> url(DbRow attachment) async => attachment['type'] == 'file'
      ? await _service.signedFileUrl(attachment['file_path'])
      : attachment['url'] as String;

  Future<void> remove(DbRow attachment) async {
    await _service.remove('attachments', attachment['id']);
    if (attachment['type'] == 'file') {
      await _service.removeFile(attachment['file_path']);
    }
  }
}

class AttachmentCleanupFailure implements Exception {
  const AttachmentCleanupFailure();
}
