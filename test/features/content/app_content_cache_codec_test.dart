import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/content/data/app_content_cache_codec.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';

void main() {
  const codec = AppContentCacheCodec();

  test('round-trips a validated content snapshot', () {
    const content = AppContent(entries: {'map.all': 'Tümü'}, version: 'all:2');
    final decoded = codec.decode(codec.encode(content));

    expect(decoded?.version, 'all:2');
    expect(decoded?.entries, {'map.all': 'Tümü'});
  });

  test('ignores corrupt cache instead of crashing startup', () {
    expect(codec.decode('{broken-json'), isNull);
    expect(codec.decode('{"entries":[]}'), isNull);
  });
}
