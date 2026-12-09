import 'package:flutter/foundation.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:ps_track/domain/models/task_item.dart';

enum ImportMode {
  merge('รวมข้อมูล (Merge)', 'เพิ่มรายการใหม่และอัปเดตเฉพาะรายการที่ใหม่กว่า'),
  replace('แทนที่ทั้งหมด (Replace)', 'ล้างข้อมูลเดิมทั้งหมดแล้วนำเข้าจากไฟล์');

  const ImportMode(this.title, this.subtitle);

  final String title;
  final String subtitle;
}

@immutable
class BackupPayload {
  const BackupPayload({
    required this.schemaVersion,
    required this.exportedAt,
    required this.tasks,
    required this.notes,
  });

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final DateTime exportedAt;
  final List<TaskItem> tasks;
  final List<NoteItem> notes;
}

class BackupValidationException implements Exception {
  const BackupValidationException(this.message);

  final String message;

  @override
  String toString() => 'BackupValidationException: $message';
}
