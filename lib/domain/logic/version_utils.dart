class VersionUtils {
  const VersionUtils._();

  /// Parses semantic version strings such as "1.1.0", "v1.2.0", or "1.1.0+2"
  /// into a 3-element [major, minor, patch] list.
  static List<int> parseSemver(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '');
    final core = cleaned.split('+').first.split('-').first;
    final parts = core.split('.');
    int parsePart(int index) =>
        index < parts.length ? (int.tryParse(parts[index]) ?? 0) : 0;
    return [parsePart(0), parsePart(1), parsePart(2)];
  }

  /// Returns true when [latest] is strictly newer than [current].
  static bool isNewerVersion({
    required String current,
    required String latest,
  }) {
    final c = parseSemver(current);
    final l = parseSemver(latest);
    for (var i = 0; i < 3; i++) {
      if (l[i] != c[i]) return l[i] > c[i];
    }
    return false;
  }
}
