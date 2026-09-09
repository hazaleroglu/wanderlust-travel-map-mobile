import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/core/search/turkish_search.dart';

void main() {
  test('normalizes Turkish characters and whitespace', () {
    expect(normalizeForSearch('  Ölüdeniz, Şövalye  '), 'oludeniz sovalye');
    expect(normalizeForSearch('İstanbul Çeşme'), 'istanbul cesme');
  });
}
