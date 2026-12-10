import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/presentation/theme/app_theme.dart';
import 'package:ps_track/presentation/theme/note_colors.dart';
import 'package:ps_track/presentation/theme/tab_palettes.dart';

void main() {
  group('TabPalettes & AppTheme', () {
    test('provides distinct seed colors for each of the 3 tabs', () {
      expect(TabPalettes.all.length, 3);
      final seeds = TabPalettes.all.map((p) => p.seed).toSet();
      expect(seeds.length, 3);
    });

    test('falls back safely when tab index is out of range', () {
      expect(TabPalettes.forIndex(-1), TabPalettes.tasks);
      expect(TabPalettes.forIndex(99), TabPalettes.tasks);
    });

    test('builds light and dark themes with matching brightness per tab', () {
      for (var i = 0; i < TabPalettes.all.length; i++) {
        final light = AppTheme.forTab(i, Brightness.light);
        final dark = AppTheme.forTab(i, Brightness.dark);

        expect(light.brightness, Brightness.light);
        expect(dark.brightness, Brightness.dark);
        expect(
          light.scaffoldBackgroundColor,
          TabPalettes.forIndex(i).lightSurface,
        );
        expect(
          dark.scaffoldBackgroundColor,
          TabPalettes.forIndex(i).darkSurface,
        );
      }
    });
  });

  group('NoteColorPalette', () {
    test('normalizes out-of-range indices to 0', () {
      expect(NoteColorPalette.normalizeIndex(-5), 0);
      expect(NoteColorPalette.normalizeIndex(NoteColorPalette.values.length), 0);
      expect(NoteColorPalette.normalizeIndex(3), 3);
    });

    test('returns distinct light and dark backgrounds for each pastel', () {
      for (var i = 0; i < NoteColorPalette.values.length; i++) {
        final pastel = NoteColorPalette.of(i);
        expect(
          pastel.background(Brightness.light),
          isNot(equals(pastel.background(Brightness.dark))),
        );
      }
    });
  });
}
