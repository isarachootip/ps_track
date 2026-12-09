import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ps_track/domain/logic/backup_codec.dart';
import 'package:ps_track/domain/models/backup_payload.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:ps_track/presentation/providers/notes_notifier.dart';
import 'package:ps_track/presentation/providers/tasks_notifier.dart';

class BackupController {
  BackupController(this._ref);

  final Ref _ref;

  Future<String> exportBackup() async {
    final payload = await _ref.read(backupRepositoryProvider).exportPayload();
    final jsonText = BackupCodec.encode(payload);
    return _ref.read(backupFileServiceProvider).exportJsonFile(jsonText);
  }

  Future<BackupPayload?> pickAndParseBackup() async {
    final raw = await _ref.read(backupFileServiceProvider).pickAndReadJsonFile();
    if (raw == null) return null;
    return BackupCodec.decode(raw);
  }

  Future<void> applyImport(BackupPayload payload, ImportMode mode) async {
    await _ref.read(backupRepositoryProvider).importPayload(payload, mode);
    final freshTasks = await _ref.read(taskRepositoryProvider).getAllTasks();
    await _ref.read(notificationSchedulerProvider).rescheduleAll(freshTasks);

    _ref.invalidate(tasksProvider);
    _ref.invalidate(notesProvider);
  }
}

final backupControllerProvider = Provider<BackupController>((ref) {
  return BackupController(ref);
});
