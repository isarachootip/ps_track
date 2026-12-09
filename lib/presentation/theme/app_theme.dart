import 'package:material_ui/material_ui.dart';

class AppTheme {
  const AppTheme._();

  static const Color brandNavy = Color(0xFF14305A);
  static const Color brandCoral = Color(0xFFFF5A45);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: brandNavy,
      primary: brandNavy,
      secondary: brandCoral,
      tertiary: brandCoral,
      brightness: Brightness.light,
    );
    return _buildTheme(scheme, outlineAlpha: 0.55);
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: brandNavy,
      secondary: brandCoral,
      tertiary: brandCoral,
      brightness: Brightness.dark,
    );
    return _buildTheme(scheme, outlineAlpha: 0.35);
  }

  static ThemeData _buildTheme(
    ColorScheme scheme, {
    required double outlineAlpha,
  }) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      appBarTheme: const AppBarTheme(centerTitle: false),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: outlineAlpha),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
