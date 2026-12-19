import 'package:flutter_test/flutter_test.dart';
import 'package:ps_track/data/services/sync_codec.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/domain/models/task_status.dart';

void main() {
  final now = DateTime(2026, 12, 11, 10, 0);

  TaskItem makeTask(String id, TaskStatus status) {
    return TaskItem(
      id: id,
      title: 'Task $id',
      scheduledDate: DateTime(2026, 12, 11),
      notificationId: id.hashCode,
      status: status,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('filterActiveTasks returns only unclosed tasks (open & inProgress)', () {
    final tasks = [
      makeTask('1', TaskStatus.open),
      makeTask('2', TaskStatus.inProgress),
      makeTask('3', TaskStatus.completed),
      makeTask('4', TaskStatus.cancelled),
    ];

    final active = filterActiveTasks(tasks, TaskFilter.all, now);
    expect(active.map((t) => t.id), ['1', '2']);
  });

  test('SyncCodec round-trips TaskItem with status, personalTemplateId, and deletedAt', () {
    final original = makeTask('t1', TaskStatus.inProgress).copyWith(
      description: 'desc',
      personalTemplateId: 'tpl-raw1',
      deletedAt: now,
    );
    final wire = SyncCodec.taskToWire(original);
    final decoded = SyncCodec.taskFromWire(Map<String, dynamic>.from(wire));

    expect(decoded.id, original.id);
    expect(decoded.status, TaskStatus.inProgress);
    expect(decoded.personalTemplateId, 'tpl-raw1');
    expect(decoded.isClosed, isFalse);
    expect(decoded.deletedAt, isNotNull);
  });
}
