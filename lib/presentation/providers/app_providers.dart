import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ps_track/data/db/app_database.dart';
import 'package:ps_track/data/repositories/backup_repository.dart';
import 'package:ps_track/data/repositories/note_repository.dart';
import 'package:ps_track/data/repositories/personal_template_repository.dart';
import 'package:ps_track/data/repositories/task_repository.dart';
import 'package:ps_track/data/services/auth_api_service.dart';
import 'package:ps_track/data/services/backup_file_service.dart';
import 'package:ps_track/data/services/notification_service.dart';
import 'package:ps_track/data/services/sync_service.dart';
import 'package:ps_track/data/services/token_storage.dart';
import 'package:ps_track/data/services/update_service.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepository(ref.watch(appDatabaseProvider));
});

final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepository(ref.watch(appDatabaseProvider));
});

final personalTemplateRepositoryProvider =
    Provider<PersonalTemplateRepository>((ref) {
  return PersonalTemplateRepository(ref.watch(appDatabaseProvider));
});

final backupRepositoryProvider = Provider<BackupRepository>((ref) {
  return BackupRepository(ref.watch(appDatabaseProvider));
});

final notificationSchedulerProvider = Provider<NotificationScheduler>((ref) {
  return LocalNotificationService();
});

final backupFileServiceProvider = Provider<BackupFileService>((ref) {
  return const BackupFileService();
});

final updateServiceProvider = Provider<UpdateService>((ref) {
  return UpdateService();
});

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return SecureTokenStorage();
});

final authApiServiceProvider = Provider<AuthApiService>((ref) {
  return AuthApiService();
});

final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(
    appDatabase: ref.watch(appDatabaseProvider),
    taskRepository: ref.watch(taskRepositoryProvider),
    noteRepository: ref.watch(noteRepositoryProvider),
    personalTemplateRepository: ref.watch(personalTemplateRepositoryProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
    authApiService: ref.watch(authApiServiceProvider),
  );
});

final appVersionProvider = FutureProvider<AppVersionInfo>((ref) {
  return ref.watch(updateServiceProvider).getCurrentVersion();
});

class TaskFilterNotifier extends Notifier<TaskFilter> {
  @override
  TaskFilter build() => TaskFilter.today;

  void setFilter(TaskFilter filter) => state = filter;
}

final taskFilterProvider =
    NotifierProvider<TaskFilterNotifier, TaskFilter>(TaskFilterNotifier.new);

class SelectedScheduleDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => normalizeDate(DateTime.now());

  void setDate(DateTime date) => state = normalizeDate(date);
}

final selectedScheduleDateProvider =
    NotifierProvider<SelectedScheduleDateNotifier, DateTime>(
  SelectedScheduleDateNotifier.new,
);

class NoteSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;
}

final noteSearchQueryProvider =
    NotifierProvider<NoteSearchQueryNotifier, String>(
  NoteSearchQueryNotifier.new,
);
