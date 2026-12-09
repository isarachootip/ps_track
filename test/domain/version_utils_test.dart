import 'package:flutter_test/flutter_test.dart';
import 'package:ps_track/domain/logic/version_utils.dart';

void main() {
  group('VersionUtils.isNewerVersion', () {
    test('detects newer major, minor, and patch versions', () {
      expect(
        VersionUtils.isNewerVersion(current: '1.1.0', latest: 'v1.2.0'),
        isTrue,
      );
      expect(
        VersionUtils.isNewerVersion(current: '1.1.0+2', latest: '1.1.1'),
        isTrue,
      );
      expect(
        VersionUtils.isNewerVersion(current: '1.9.9', latest: '2.0.0'),
        isTrue,
      );
    });

    test('returns false for same or older versions', () {
      expect(
        VersionUtils.isNewerVersion(current: '1.1.0', latest: 'v1.1.0'),
        isFalse,
      );
      expect(
        VersionUtils.isNewerVersion(current: '1.2.0', latest: '1.1.9'),
        isFalse,
      );
    });
  });
}
