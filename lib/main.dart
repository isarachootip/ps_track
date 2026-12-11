import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/data/db/app_database.dart';
import 'package:ps_track/data/repositories/task_repository.dart';
import 'package:ps_track/data/services/notification_service.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:ps_track/presentation/providers/auth_notifier.dart';
import 'package:ps_track/presentation/screens/home_shell.dart';
import 'package:ps_track/presentation/screens/login_screen.dart';
import 'package:ps_track/presentation/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final appDatabase = AppDatabase();
  final notificationService = LocalNotificationService();
  await notificationService.initialize();

  // Keep upcoming daily/recurring alarms synced within Android OS limits.
  final existingTasks = await TaskRepository(appDatabase).getAllTasks();
  await notificationService.rescheduleAll(existingTasks);

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(appDatabase),
        notificationSchedulerProvider.overrideWithValue(notificationService),
      ],
      child: const PsTrackApp(),
    ),
  );
}

class PsTrackApp extends ConsumerWidget {
  const PsTrackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return MaterialApp(
      title: 'Put & Track',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: authState.isLoading
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : authState.isAuthenticated
              ? const HomeShell()
              : const LoginScreen(),
    );
  }
}
