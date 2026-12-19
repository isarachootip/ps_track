import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ps_track/data/services/token_storage.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';

class AuthState {
  const AuthState({
    this.tokens,
    this.isLoading = false,
  });

  final StoredAuthTokens? tokens;
  final bool isLoading;

  bool get isAuthenticated => tokens != null;
  String? get email => tokens?.email;
  String? get role => tokens?.role;
}

class AuthNotifier extends Notifier<AuthState> {
  static const _activeEmailKey = 'active_user_email';
  static const _lastSyncedKey = 'last_synced_at';

  @override
  AuthState build() {
    Future.microtask(_restore);
    return const AuthState(isLoading: true);
  }

  Future<void> _restore() async {
    final stored = await ref.read(tokenStorageProvider).read();
    state = AuthState(tokens: stored, isLoading: false);
  }

  /// Exchanges a one-time Google OAuth mobile code for JWT/refresh tokens,
  /// saves tokens, and returns true if unowned local data exists and needs
  /// user confirmation before merging.
  Future<bool> loginWithGoogleCode(String code) async {
    final tokens =
        await ref.read(authApiServiceProvider).exchangeGoogleCode(code);
    final db = ref.read(appDatabaseProvider);
    final previousEmail = await db.getSyncMeta(_activeEmailKey);
    final localTasks = await ref.read(taskRepositoryProvider).getAllTasks();
    final localNotes = await ref.read(noteRepositoryProvider).getAllNotes();

    await ref.read(tokenStorageProvider).write(tokens);
    await db.setSyncMeta(_activeEmailKey, tokens.email);

    final hasUnownedLocalData = previousEmail == null &&
        (localTasks.isNotEmpty || localNotes.isNotEmpty);

    if (previousEmail != null && previousEmail != tokens.email) {
      await ref.read(taskRepositoryProvider).clearAllTasks();
      await ref.read(noteRepositoryProvider).clearAllNotes();
      await ref.read(personalTemplateRepositoryProvider).clearAll();
      await db.deleteSyncMeta(_lastSyncedKey);
    }

    state = AuthState(tokens: tokens, isLoading: false);
    return hasUnownedLocalData;
  }

  Future<void> clearLocalDataBeforeSync() async {
    final db = ref.read(appDatabaseProvider);
    await ref.read(taskRepositoryProvider).clearAllTasks();
    await ref.read(noteRepositoryProvider).clearAllNotes();
    await ref.read(personalTemplateRepositoryProvider).clearAll();
    await db.deleteSyncMeta(_lastSyncedKey);
  }

  Future<void> logout() async {
    final current = state.tokens;
    await ref.read(authApiServiceProvider).logout(current?.refreshToken);
    await ref.read(tokenStorageProvider).clear();
    state = const AuthState(tokens: null, isLoading: false);
  }
}

final authProvider =
    NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
