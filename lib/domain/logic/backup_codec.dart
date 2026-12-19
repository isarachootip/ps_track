import 'dart:convert';

import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/backup_payload.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';

class BackupCodec {
  const BackupCodec._();

  static String encode(BackupPayload payload) {
    final map = <String, Object?>{
      'schemaVersion': payload.schemaVersion,
      'exportedAt': payload.exportedAt.toIso8601String(),
      'tasks': payload.tasks.map(_taskToJson).toList(),
      'notes': payload.notes.map(_noteToJson).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  static BackupPayload decode(String rawJson) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException {
      throw const BackupValidationException('ไฟล์ JSON รูปแบบไม่ถูกต้อง');
    }

    if (decoded is! Map<String, Object?>) {
      throw const BackupValidationException('โครงสร้างไฟล์สำรองไม่ถูกต้อง');
    }

    final schemaVersion = decoded['schemaVersion'];
    if (schemaVersion is! int ||
        schemaVersion < 1 ||
        schemaVersion > BackupPayload.currentSchemaVersion) {
      throw const BackupValidationException(
        'เวอร์ชันของไฟล์สำรองไม่รองรับ',
      );
    }

    final exportedAtRaw = decoded['exportedAt'];
    final exportedAt = exportedAtRaw is String
        ? DateTime.tryParse(exportedAtRaw)
        : null;
    if (exportedAt == null) {
      throw const BackupValidationException('ไม่พบเวลาส่งออกข้อมูลที่ถูกต้อง');
    }

    final rawTasks = decoded['tasks'];
    final rawNotes = decoded['notes'];
    if (rawTasks is! List<Object?> || rawNotes is! List<Object?>) {
      throw const BackupValidationException('ข้อมูล tasks หรือ notes ไม่ถูกต้อง');
    }

    final tasks = rawTasks.map(_taskFromJson).toList();
    final notes = rawNotes.map(_noteFromJson).toList();

    return BackupPayload(
      schemaVersion: schemaVersion,
      exportedAt: exportedAt,
      tasks: tasks,
      notes: notes,
    );
  }

  static Map<String, Object?> _taskToJson(TaskItem t) => <String, Object?>{
        'id': t.id,
        'title': t.title,
        'description': t.description,
        'scheduledDate':
            t.scheduledDate != null ? formatDateIso(t.scheduledDate!) : null,
        'startMinutes': t.startMinutes,
        'endMinutes': t.endMinutes,
        'repeatRule': t.repeatRule.storageKey,
        'repeatEndDate':
            t.repeatEndDate != null ? formatDateIso(t.repeatEndDate!) : null,
        'repeatWeekdays': t.repeatWeekdays,
        'recurrenceGroupId': t.recurrenceGroupId,
        'personalTemplateId': t.personalTemplateId,
        'reminderOffsetMinutes': t.reminderOffsetMinutes,
        'notificationId': t.notificationId,
        'isCompleted': t.isCompleted,
        'completedAt': t.completedAt?.toIso8601String(),
        'createdAt': t.createdAt.toIso8601String(),
        'updatedAt': t.updatedAt.toIso8601String(),
      };

  static TaskItem _taskFromJson(Object? raw) {
    if (raw is! Map<String, Object?>) {
      throw const BackupValidationException('รายการ Task ในไฟล์ไม่ถูกต้อง');
    }
    final id = raw['id'];
    final title = raw['title'];
    final notificationId = raw['notificationId'];
    final isCompleted = raw['isCompleted'];
    final createdAt = _parseRequiredDateTime(raw['createdAt'], 'createdAt');
    final updatedAt = _parseRequiredDateTime(raw['updatedAt'], 'updatedAt');

    if (id is! String || id.isEmpty || title is! String || title.trim().isEmpty) {
      throw const BackupValidationException('ข้อมูล id หรือ title ของ Task หายไป');
    }
    if (notificationId is! int || isCompleted is! bool) {
      throw const BackupValidationException('สถานะของ Task ไม่ถูกต้อง');
    }

    final task = TaskItem(
      id: id,
      title: title,
      description: raw['description'] is String ? raw['description']! as String : null,
      scheduledDate: parseDateIso(
        raw['scheduledDate'] is String ? raw['scheduledDate']! as String : null,
      ),
      startMinutes: raw['startMinutes'] is int ? raw['startMinutes']! as int : null,
      endMinutes: raw['endMinutes'] is int ? raw['endMinutes']! as int : null,
      repeatRule: RepeatRule.fromStorageKey(
        raw['repeatRule'] is String ? raw['repeatRule']! as String : null,
      ),
      repeatEndDate: parseDateIso(
        raw['repeatEndDate'] is String ? raw['repeatEndDate']! as String : null,
      ),
      repeatWeekdays: raw['repeatWeekdays'] is List<Object?>
          ? (raw['repeatWeekdays']! as List<Object?>).whereType<int>().toList()
          : const [],
      recurrenceGroupId: raw['recurrenceGroupId'] is String
          ? raw['recurrenceGroupId']! as String
          : null,
      personalTemplateId: raw['personalTemplateId'] is String
          ? raw['personalTemplateId']! as String
          : null,
      reminderOffsetMinutes: raw['reminderOffsetMinutes'] is int
          ? raw['reminderOffsetMinutes']! as int
          : null,
      notificationId: notificationId,
      isCompleted: isCompleted,
      completedAt: raw['completedAt'] is String
          ? DateTime.tryParse(raw['completedAt']! as String)
          : null,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );

    final error = task.validate();
    if (error != null) {
      throw BackupValidationException('Task "$title" ไม่ถูกต้อง: $error');
    }
    return task;
  }

  static Map<String, Object?> _noteToJson(NoteItem n) => <String, Object?>{
        'id': n.id,
        'title': n.title,
        'content': n.content,
        'isPinned': n.isPinned,
        'colorIndex': n.colorIndex,
        'createdAt': n.createdAt.toIso8601String(),
        'updatedAt': n.updatedAt.toIso8601String(),
      };

  static NoteItem _noteFromJson(Object? raw) {
    if (raw is! Map<String, Object?>) {
      throw const BackupValidationException('รายการ Note ในไฟล์ไม่ถูกต้อง');
    }
    final id = raw['id'];
    final title = raw['title'];
    final content = raw['content'];
    final isPinned = raw['isPinned'];
    final rawColorIndex = raw['colorIndex'];
    final createdAt = _parseRequiredDateTime(raw['createdAt'], 'createdAt');
    final updatedAt = _parseRequiredDateTime(raw['updatedAt'], 'updatedAt');

    if (id is! String || id.isEmpty || title is! String || content is! String) {
      throw const BackupValidationException('ข้อมูล Note ไม่ครบถ้วน');
    }
    if (isPinned is! bool) {
      throw const BackupValidationException('สถานะปักหมุดของ Note ไม่ถูกต้อง');
    }

    return NoteItem(
      id: id,
      title: title,
      content: content,
      isPinned: isPinned,
      colorIndex: rawColorIndex is int && rawColorIndex >= 0 ? rawColorIndex : 0,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static DateTime _parseRequiredDateTime(Object? raw, String fieldName) {
    if (raw is String) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) return parsed;
    }
    throw BackupValidationException('ฟิลด์วันที่ $fieldName ไม่ถูกต้อง');
  }
}
