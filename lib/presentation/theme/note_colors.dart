import 'package:material_ui/material_ui.dart';

@immutable
class NotePastelColor {
  const NotePastelColor({
    required this.name,
    required this.lightBg,
    required this.lightBorder,
    required this.darkBg,
    required this.darkBorder,
    required this.swatch,
    required this.accent,
  });

  final String name;
  final Color lightBg;
  final Color lightBorder;
  final Color darkBg;
  final Color darkBorder;
  final Color swatch;
  final Color accent;

  Color background(Brightness brightness) =>
      brightness == Brightness.dark ? darkBg : lightBg;

  Color border(Brightness brightness) =>
      brightness == Brightness.dark ? darkBorder : lightBorder;
}

class NoteColorPalette {
  const NoteColorPalette._();

  static const List<NotePastelColor> values = <NotePastelColor>[
    NotePastelColor(
      name: 'เหลืองครีม',
      lightBg: Color(0xFFFFF6CC),
      lightBorder: Color(0xFFF2D675),
      darkBg: Color(0xFF332B14),
      darkBorder: Color(0xFF6B5924),
      swatch: Color(0xFFFDE047),
      accent: Color(0xFFD97706),
    ),
    NotePastelColor(
      name: 'ชมพูบลัช',
      lightBg: Color(0xFFFFE4EC),
      lightBorder: Color(0xFFF7B2C8),
      darkBg: Color(0xFF351924),
      darkBorder: Color(0xFF74324C),
      swatch: Color(0xFFF472B6),
      accent: Color(0xFFDB2777),
    ),
    NotePastelColor(
      name: 'ฟ้าสกาย',
      lightBg: Color(0xFFE0F2FE),
      lightBorder: Color(0xFF93D5FB),
      darkBg: Color(0xFF13293A),
      darkBorder: Color(0xFF285B7E),
      swatch: Color(0xFF38BDF8),
      accent: Color(0xFF0284C7),
    ),
    NotePastelColor(
      name: 'เขียวมิ้นต์',
      lightBg: Color(0xFFDCFCE7),
      lightBorder: Color(0xFF86EFAC),
      darkBg: Color(0xFF132E21),
      darkBorder: Color(0xFF256547),
      swatch: Color(0xFF34D399),
      accent: Color(0xFF059669),
    ),
    NotePastelColor(
      name: 'ม่วงลาเวนเดอร์',
      lightBg: Color(0xFFEDE9FE),
      lightBorder: Color(0xFFC4B5FD),
      darkBg: Color(0xFF241B38),
      darkBorder: Color(0xFF533E82),
      swatch: Color(0xFFA78BFA),
      accent: Color(0xFF7C3AED),
    ),
    NotePastelColor(
      name: 'ส้มพีช',
      lightBg: Color(0xFFFFEDD5),
      lightBorder: Color(0xFFFDBA74),
      darkBg: Color(0xFF362114),
      darkBorder: Color(0xFF7C4A24),
      swatch: Color(0xFFFB923C),
      accent: Color(0xFFEA580C),
    ),
  ];

  static int normalizeIndex(int index) {
    if (index < 0 || index >= values.length) {
      return 0;
    }
    return index;
  }

  static NotePastelColor of(int index) => values[normalizeIndex(index)];
}
