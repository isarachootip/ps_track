import 'package:flutter_test/flutter_test.dart';
import 'package:ps_track/data/services/auth_api_service.dart';

void main() {
  group('AuthApiService Google OAuth helpers', () {
    final service = AuthApiService(baseUrl: 'https://pt.tamadee.online/');

    test('builds mobile Google start URL without double slash', () {
      expect(
        service.googleMobileStartUrl,
        'https://pt.tamadee.online/api/auth/google/start?platform=mobile',
      );
    });

    test('extracts exchange code from valid deep-link callback', () {
      expect(
        service.parseGoogleCallbackCode(
          'pstrack://auth/callback?code=abc123exchange456',
        ),
        'abc123exchange456',
      );
    });

    test('maps not_whitelisted error callback to 403 AuthApiException', () {
      expect(
        () => service.parseGoogleCallbackCode(
          'pstrack://auth/callback?error=not_whitelisted',
        ),
        throwsA(
          isA<AuthApiException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.message, 'message', contains('Whitelist')),
        ),
      );
    });

    test('rejects callback with missing code', () {
      expect(
        () => service.parseGoogleCallbackCode('pstrack://auth/callback'),
        throwsA(isA<AuthApiException>()),
      );
    });
  });
}
