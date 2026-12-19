import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:ps_track/domain/models/personal_template.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/domain/models/task_status.dart';

class SyncCodec {
  const SyncCodec._();

  static Map<String, Object?> taskToWire(TaskItem t) => {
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
        'repeatWeekdays':
            t.repeatWeekdays.isEmpty ? null : t.repeatWeekdays.join(','),
        'recurrenceGroupId': t.recurrenceGroupId,
        'personalTemplateId': t.personalTemplateId,
        'reminderOffsetMinutes': t.reminderOffsetMinutes,
        'notificationId': t.notificationId,
        'status': t.status.storageKey,
        'isCompleted': t.isCompleted,
        'completedAt': t.completedAt?.toUtc().toIso8601String(),
        'createdAt': t.createdAt.toUtc().toIso8601String(),
        'updatedAt': t.updatedAt.toUtc().toIso8601String(),
        'deletedAt': t.deletedAt?.toUtc().toIso8601String(),
      };

  static TaskItem taskFromWire(Map<String, dynamic> json) {
    final rawWeekdays = json['repeatWeekdays'] as String?;
    final weekdays = rawWeekdays == null || rawWeekdays.trim().isEmpty
        ? const <int>[]
        : rawWeekdays
            .split(',')
            .map((s) => int.tryParse(s.trim()))
            .whereType<int>()
            .toList();

    return TaskItem(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      scheduledDate: parseDateIso(json['scheduledDate'] as String?),
      startMinutes: json['startMinutes'] as int?,
      endMinutes: json['endMinutes'] as int?,
      repeatRule: RepeatRule.fromStorageKey(json['repeatRule'] as String?),
      repeatEndDate: parseDateIso(json['repeatEndDate'] as String?),
      repeatWeekdays: weekdays,
      recurrenceGroupId: json['recurrenceGroupId'] as String?,
      personalTemplateId: json['personalTemplateId'] as String?,
      reminderOffsetMinutes: json['reminderOffsetMinutes'] as int?,
      notificationId: (json['notificationId'] as int?) ?? 0,
      status: TaskStatus.fromStorageKey(
        json['status'] as String?,
        legacyIsCompleted: (json['isCompleted'] as bool?) ?? false,
      ),
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'] as String).toLocal()
          : null,
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
      deletedAt: json['deletedAt'] != null
          ? DateTime.parse(json['deletedAt'] as String).toLocal()
          : null,
    );
  }

  static Map<String, Object?> noteToWire(NoteItem n) => {
        'id': n.id,
        'title': n.title,
        'content': n.content,
        'isPinned': n.isPinned,
        'colorIndex': n.colorIndex,
        'createdAt': n.createdAt.toUtc().toIso8601String(),
        'updatedAt': n.updatedAt.toUtc().toIso8601String(),
        'deletedAt': n.deletedAt?.toUtc().toIso8601String(),
      };

  static NoteItem noteFromWire(Map<String, dynamic> json) {
    return NoteItem(
      id: json['id'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      isPinned: (json['isPinned'] as bool?) ?? false,
      colorIndex: (json['colorIndex'] as int?) ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
      deletedAt: json['deletedAt'] != null
          ? DateTime.parse(json['deletedAt'] as String).toLocal()
          : null,
    );
  }

  static PersonalTemplate personalTemplateFromWire(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>?) ?? const <dynamic>[];
    final items = rawItems
        .map((e) => PersonalTemplateItem.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return PersonalTemplate(
      id: json['id'] as String,
      code: json['code'] as String,
      name: json['name'] as String,
      category: (json['category'] as String?) ?? '',
      description: json['description'] as String?,
      items: items,
      updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
    );
  }
}
