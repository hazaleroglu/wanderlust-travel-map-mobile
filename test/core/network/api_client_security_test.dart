import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/core/network/api_client.dart';

void main() {
  group('resolveApiBaseUrl', () {
    test('uses HTTPS production API when release value is omitted', () {
      expect(
        resolveApiBaseUrl(
          configured: '',
          isRelease: true,
          isAndroid: true,
        ),
        'https://api.wanderlusttravelguide.com/api/v1',
      );
    });

    test('rejects cleartext API URL in release builds', () {
      expect(
        () => resolveApiBaseUrl(
          configured: 'http://api.example.com/api/v1',
          isRelease: true,
          isAndroid: true,
        ),
        throwsStateError,
      );
    });

    test('uses production API by default for debug builds', () {
      expect(
        resolveApiBaseUrl(
          configured: '',
          isRelease: false,
          isAndroid: true,
        ),
        'https://api.wanderlusttravelguide.com/api/v1',
      );
    });

    test('rejects non-HTTP schemes', () {
      expect(
        () => resolveApiBaseUrl(
          configured: 'file:///tmp/api',
          isRelease: false,
          isAndroid: false,
        ),
        throwsStateError,
      );
    });
  });
}
