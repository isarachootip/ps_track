import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:ps_track/presentation/providers/notes_notifier.dart';
import 'package:ps_track/presentation/providers/personal_templates_notifier.dart';
import 'package:ps_track/presentation/providers/tasks_notifier.dart';

enum SyncStatus { idle, syncing, synced, offline, error }

class SyncUiState {
  const SyncUiState({
    this.status = SyncStatus.idle,
    this.lastSyncedAt,
    this.errorMessage,
  });

  final SyncStatus status;
  final DateTime? lastSyncedAt;
  final String? errorMessage;
}

class SyncNotifier extends Notifier<SyncUiState> {
  @override
  SyncUiState build() => const SyncUiState();

  Future<void> syncNow({bool silent = false}) async {
    if (state.status == SyncStatus.syncing) return;
    if (!silent) {
      state = SyncUiState(
        status: SyncStatus.syncing,
        lastSyncedAt: state.lastSyncedAt,
      );
    }
    try {
      final result = await ref.read(syncServiceProvider).syncNow();
      if (result == null) {
        state = const SyncUiState(status: SyncStatus.idle);
        return;
      }
      if (result.pulledTasks > 0) {
        ref.invalidate(tasksProvider);
      }
      if (result.pulledNotes > 0) {
        ref.invalidate(notesProvider);
      }
      if (result.templatesSynced) {
        ref.invalidate(personalTemplatesProvider);
      }
      state = SyncUiState(
        status: SyncStatus.synced,
        lastSyncedAt: result.serverTime.toLocal(),
      );
    } catch (e) {
      state = SyncUiState(
        status: SyncStatus.offline,
        lastSyncedAt: state.lastSyncedAt,
        errorMessage: e.toString(),
      );
    }
  }
}

final syncProvider =
    NotifierProvider<SyncNotifier, SyncUiState>(SyncNotifier.new);
