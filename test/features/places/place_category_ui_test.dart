import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';

void main() {
  test('adventure places use the coral lightning identity', () {
    expect(PlaceCategory.adventure.emoji, '⚡');
    expect(PlaceCategory.adventure.colorValue, 0xFFFF6B57);
  });
}
