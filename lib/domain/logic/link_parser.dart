class TextLinkSegment {
  const TextLinkSegment.text(this.text) : uri = null;

  const TextLinkSegment.link({required this.text, required Uri this.uri});

  final String text;
  final Uri? uri;

  bool get isLink => uri != null;
}

class ExtractedWebLink {
  const ExtractedWebLink({required this.text, required this.uri});

  final String text;
  final Uri uri;
}

abstract final class LinkParser {
  static final RegExp _candidateRegex = RegExp(
    r'''(?:https?://|(?<![a-zA-Z0-9@._-])www\.)[^\s<>"{}|\\^`]+''',
    caseSensitive: false,
  );

  static final RegExp _trailingPunctuation = RegExp(r'''[.,;:!?'"”’\]}]$''');
  static final RegExp _httpPrefix = RegExp(r'^https?://', caseSensitive: false);

  static List<TextLinkSegment> parse(String input) {
    if (input.isEmpty) return const [];

    final segments = <TextLinkSegment>[];
    var cursor = 0;

    for (final match in _candidateRegex.allMatches(input)) {
      if (match.start > cursor) {
        _appendText(segments, input.substring(cursor, match.start));
      }

      final raw = match.group(0)!;
      final trimmed = _trimTrailingPunctuation(raw);
      final trailing = raw.substring(trimmed.length);
      final uri = trimmed.isNotEmpty ? _toSafeHttpUri(trimmed) : null;

      if (uri != null) {
        segments.add(TextLinkSegment.link(text: trimmed, uri: uri));
        _appendText(segments, trailing);
      } else {
        _appendText(segments, raw);
      }

      cursor = match.end;
    }

    if (cursor < input.length) {
      _appendText(segments, input.substring(cursor));
    }

    return segments;
  }

  static List<ExtractedWebLink> extractUniqueLinks(String input) {
    final seen = <String>{};
    final links = <ExtractedWebLink>[];

    for (final segment in parse(input)) {
      final uri = segment.uri;
      if (uri == null) continue;
      final key = uri.toString().toLowerCase();
      if (seen.add(key)) {
        links.add(ExtractedWebLink(text: segment.text, uri: uri));
      }
    }

    return links;
  }

  static String _trimTrailingPunctuation(String raw) {
    var result = raw;
    while (result.isNotEmpty) {
      if (_trailingPunctuation.hasMatch(result)) {
        result = result.substring(0, result.length - 1);
        continue;
      }
      if (result.endsWith(')')) {
        final opens = '('.allMatches(result).length;
        final closes = ')'.allMatches(result).length;
        if (closes > opens) {
          result = result.substring(0, result.length - 1);
          continue;
        }
      }
      break;
    }
    return result;
  }

  static Uri? _toSafeHttpUri(String candidate) {
    final normalized =
        _httpPrefix.hasMatch(candidate) ? candidate : 'https://$candidate';
    final uri = Uri.tryParse(normalized);
    if (uri == null) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    if (uri.host.isEmpty || (!uri.host.contains('.') && uri.host != 'localhost')) {
      return null;
    }
    return uri;
  }

  static void _appendText(List<TextLinkSegment> segments, String value) {
    if (value.isEmpty) return;
    if (segments.isNotEmpty && !segments.last.isLink) {
      segments[segments.length - 1] =
          TextLinkSegment.text(segments.last.text + value);
    } else {
      segments.add(TextLinkSegment.text(value));
    }
  }
}
