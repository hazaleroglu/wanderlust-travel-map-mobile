import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';

void main() {
  test('remote value overrides bundled fallback', () {
    const content = AppContent(
      entries: {'navigation.explore': 'Yeni Keşfet'},
      version: 'v2',
    );

    expect(content.text('navigation.explore'), 'Yeni Keşfet');
    expect(content.text('navigation.routes'), 'Rotalar');
  });

  test('unknown keys remain visible for configuration diagnostics', () {
    expect(AppContent.fallback.text('missing.key'), 'missing.key');
  });

  test('rejects malformed and oversized remote content defensively', () {
    final content = AppContent.fromRemote(
      version: 'unsafe',
      entries: {
        'valid.title': ' Güvenli ',
        'invalid key': 'Metin',
        'too.long': List.filled(501, 'x').join(),
        'broken.placeholder': 'Merhaba {name',
      },
    );

    expect(content.entries, {'valid.title': 'Güvenli'});
  });

  test('uses locale-aware plural and decimal formatting', () {
    const english = AppContent(
      locale: 'en-US',
      entries: {
        'stops.one': '{count} stop',
        'stops.other': '{count} stops',
      },
    );
    const turkish = AppContent(locale: 'tr-TR', entries: {});

    expect(english.plural('stops', 1), '1 stop');
    expect(english.plural('stops', 2), '2 stops');
    expect(english.number(12.5, decimalDigits: 1), '12.5');
    expect(turkish.number(12.5, decimalDigits: 1), '12,5');
  });
}
