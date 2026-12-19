import 'package:material_ui/material_ui.dart';

@immutable
class TabPalette {
  const TabPalette({
    required this.name,
    required this.seed,
    required this.accent,
    required this.lightSurface,
    required this.darkSurface,
    required this.lightCard,
    required this.darkCard,
  });

  final String name;
  final Color seed;
  final Color accent;
  final Color lightSurface;
  final Color darkSurface;
  final Color lightCard;
  final Color darkCard;

  Color scaffoldBackground(Brightness brightness) =>
      brightness == Brightness.dark ? darkSurface : lightSurface;

  Color cardBackground(Brightness brightness) =>
      brightness == Brightness.dark ? darkCard : lightCard;
}

class TabPalettes {
  const TabPalettes._();

  static const TabPalette tasks = TabPalette(
    name: 'Tasks',
    seed: Color(0xFF5B5CE6),
    accent: Color(0xFF4F46E5),
    lightSurface: Color(0xFFF4F5FF),
    darkSurface: Color(0xFF131424),
    lightCard: Color(0xFFFFFFFF),
    darkCard: Color(0xFF1C1E33),
  );

  static const TabPalette schedule = TabPalette(
    name: 'Schedule',
    seed: Color(0xFFFF6B4A),
    accent: Color(0xFFF95738),
    lightSurface: Color(0xFFFFF6F3),
    darkSurface: Color(0xFF211512),
    lightCard: Color(0xFFFFFFFF),
    darkCard: Color(0xFF2E1E1A),
  );

  static const TabPalette notes = TabPalette(
    name: 'Notes',
    seed: Color(0xFF10B981),
    accent: Color(0xFF059669),
    lightSurface: Color(0xFFF1FBF7),
    darkSurface: Color(0xFF101F1A),
    lightCard: Color(0xFFFFFFFF),
    darkCard: Color(0xFF182C25),
  );

  static const TabPalette personal = TabPalette(
    name: 'Personal',
    seed: Color(0xFF8B5CF6),
    accent: Color(0xFF7C3AED),
    lightSurface: Color(0xFFF7F4FF),
    darkSurface: Color(0xFF191426),
    lightCard: Color(0xFFFFFFFF),
    darkCard: Color(0xFF241D36),
  );

  static const List<TabPalette> all = <TabPalette>[
    tasks,
    schedule,
    notes,
    personal,
  ];

  static TabPalette forIndex(int index) {
    if (index < 0 || index >= all.length) {
      return tasks;
    }
    return all[index];
  }
}
