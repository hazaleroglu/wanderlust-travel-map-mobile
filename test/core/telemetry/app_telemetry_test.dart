import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/core/telemetry/app_telemetry.dart';

void main() {
  test('telemetry removes credentials and personal identifiers', () {
    const jwt = 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.signature';
    final result = sanitizeTelemetryText(
      'email hazal@example.com password=Secret123 '
      'Authorization: Bearer abc.def.ghi refreshToken: opaque-value jwt=$jwt',
    );

    expect(result, isNot(contains('hazal@example.com')));
    expect(result, isNot(contains('Secret123')));
    expect(result, isNot(contains('abc.def.ghi')));
    expect(result, isNot(contains('opaque-value')));
    expect(result, isNot(contains(jwt)));
    expect(result, contains('[REDACTED]'));
  });

  test('rate limiter drops repeated errors and caps the session', () {
    var now = DateTime.utc(2026, 10, 22, 12);
    final limiter = TelemetryRateLimiter(sessionLimit: 3, now: () => now);

    expect(limiter.allow('StateError:loop'), isTrue);
    expect(limiter.allow('StateError:loop'), isFalse);
    expect(limiter.allow('FormatException:bad'), isTrue);

    now = now.add(const Duration(minutes: 6));
    expect(limiter.allow('StateError:loop'), isTrue);
    expect(limiter.allow('TypeError:other'), isFalse);
  });
}
