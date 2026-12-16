import 'package:flutter_test/flutter_test.dart';
import 'package:ps_track/domain/logic/link_parser.dart';

void main() {
  group('LinkParser.parse', () {
    test('returns plain text segment when no links exist', () {
      final segments = LinkParser.parse('ไม่มีลิงก์ในข้อความนี้');
      expect(segments, hasLength(1));
      expect(segments.first.isLink, isFalse);
      expect(segments.first.text, 'ไม่มีลิงก์ในข้อความนี้');
      expect(segments.first.uri, isNull);
    });

    test('returns empty list for empty string', () {
      expect(LinkParser.parse(''), isEmpty);
    });

    test('parses standalone https URL', () {
      final segments = LinkParser.parse('https://jhousec.online/th');
      expect(segments, hasLength(1));
      expect(segments.first.isLink, isTrue);
      expect(segments.first.text, 'https://jhousec.online/th');
      expect(segments.first.uri, Uri.parse('https://jhousec.online/th'));
    });

    test('parses http and www URLs mixed with Thai text and newlines', () {
      const input =
          'เว็บหลัก https://jhousec.online/th\nสำรอง www.example.com/docs?q=1 และ http://localhost:3000/app';
      final segments = LinkParser.parse(input);
      expect(
        segments.map((s) => (s.isLink, s.text, s.uri?.toString())).toList(),
        [
          (false, 'เว็บหลัก ', null),
          (true, 'https://jhousec.online/th', 'https://jhousec.online/th'),
          (false, '\nสำรอง ', null),
          (true, 'www.example.com/docs?q=1', 'https://www.example.com/docs?q=1'),
          (false, ' และ ', null),
          (true, 'http://localhost:3000/app', 'http://localhost:3000/app'),
        ],
      );
    });

    test('strips trailing punctuation while preserving balanced parentheses', () {
      const input =
          'ดูที่ (https://example.com/page_(1)). แล้วตามด้วย https://a.co/x, จบ!';
      final segments = LinkParser.parse(input);
      expect(
        segments.map((s) => (s.isLink, s.text, s.uri?.toString())).toList(),
        [
          (false, 'ดูที่ (', null),
          (true, 'https://example.com/page_(1)', 'https://example.com/page_(1)'),
          (false, '). แล้วตามด้วย ', null),
          (true, 'https://a.co/x', 'https://a.co/x'),
          (false, ', จบ!', null),
        ],
      );
    });

    test('ignores unsafe schemes and email addresses', () {
      const input = 'javascript:alert(1) data:text/html,hi contact@jhousec.online';
      final segments = LinkParser.parse(input);
      expect(segments, hasLength(1));
      expect(segments.first.isLink, isFalse);
      expect(segments.first.text, input);
    });
  });

  group('LinkParser.extractUniqueLinks', () {
    test('deduplicates links by normalized URI while keeping order', () {
      const input =
          'https://jhousec.online/th และ https://jhousec.online/th และ www.example.com';
      final links = LinkParser.extractUniqueLinks(input);
      expect(
        links.map((s) => (s.text, s.uri.toString())).toList(),
        [
          ('https://jhousec.online/th', 'https://jhousec.online/th'),
          ('www.example.com', 'https://www.example.com'),
        ],
      );
    });
  });
}
