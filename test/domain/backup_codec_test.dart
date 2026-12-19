import 'package:flutter_test/flutter_test.dart';
import 'package:ps_track/domain/logic/backup_codec.dart';
import 'package:ps_track/domain/models/backup_payload.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';

void main() {
  group('BackupCodec', () {
    test('round-trips tasks and notes losslessly', () {
      final now = DateTime.utc(2026, 12, 9, 3, 0);
      final payload = BackupPayload(
        schemaVersion: BackupPayload.currentSchemaVersion,
        exportedAt: now,
        tasks: [
          TaskItem(
            id: 't-1',
            title: 'Morning standup',
            description: 'Team sync',
            scheduledDate: DateTime(2026, 12, 9),
            startMinutes: 540,
            endMinutes: 570,
            repeatRule: RepeatRule.daily,
            repeatEndDate: DateTime(2026, 12, 15),
            recurrenceGroupId: 'grp-1',
            personalTemplateId: 'tpl-raw1',
            reminderOffsetMinutes: 15,
            notificationId: 1001,
            createdAt: now,
            updatedAt: now,
          ),
        ],
        notes: [
          NoteItem(
            id: 'n-1',
            title: 'Idea',
            content: 'Build offline-first tracker',
            isPinned: true,
            colorIndex: 4,
            createdAt: now,
            updatedAt: now,
          ),
        ],
      );

      final encoded = BackupCodec.encode(payload);
      final decoded = BackupCodec.decode(encoded);

      expect(decoded.schemaVersion, BackupPayload.currentSchemaVersion);
      expect(decoded.tasks, payload.tasks);
      expect(decoded.notes, payload.notes);
    });

    test('throws BackupValidationException on malformed JSON', () {
      expect(
        () => BackupCodec.decode('{not-valid-json'),
        throwsA(isA<BackupValidationException>()),
      );
    });

    test('throws BackupValidationException on unsupported schemaVersion', () {
      const json = '{"schemaVersion": 99, "exportedAt": "2026-12-09T03:00:00Z", "tasks": [], "notes": []}';
      expect(
        () => BackupCodec.decode(json),
        throwsA(isA<BackupValidationException>()),
      );
    });

    test('throws BackupValidationException on invalid task time block', () {
      const json = '''
      {
        "schemaVersion": 1,
        "exportedAt": "2026-12-09T03:00:00Z",
        "tasks": [{
          "id": "t-bad",
          "title": "Bad time",
          "startMinutes": 600,
          "endMinutes": 500,
          "repeatRule": "none",
          "notificationId": 1,
          "isCompleted": false,
          "createdAt": "2026-12-09T03:00:00Z",
          "updatedAt": "2026-12-09T03:00:00Z"
        }],
        "notes": []
      }
      ''';
      expect(
        () => BackupCodec.decode(json),
        throwsA(isA<BackupValidationException>()),
      );
    });

    test('defaults note colorIndex to 0 for legacy backups without colorIndex', () {
      const json = '''
      {
        "schemaVersion": 1,
        "exportedAt": "2026-12-09T03:00:00Z",
        "tasks": [],
        "notes": [{
          "id": "n-legacy",
          "title": "Old note",
          "content": "No color field",
          "isPinned": false,
          "createdAt": "2026-12-09T03:00:00Z",
          "updatedAt": "2026-12-09T03:00:00Z"
        }]
      }
      ''';
      final decoded = BackupCodec.decode(json);
      expect(decoded.notes.single.colorIndex, 0);
    });
  });
}
