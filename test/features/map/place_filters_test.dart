import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';

void main() {
  test('map filter interactions toggle independently and clear atomically', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(placeFiltersProvider.notifier);

    notifier.setQuery('Efes');
    notifier.toggleCategory(PlaceCategory.ancient);
    notifier.toggleFavorites();
    notifier.toggleVisited();

    final selected = container.read(placeFiltersProvider);
    expect(selected.query, 'Efes');
    expect(selected.categories, {PlaceCategory.ancient});
    expect(selected.favoritesOnly, isTrue);
    expect(selected.visitedOnly, isTrue);

    notifier.clear();
    final cleared = container.read(placeFiltersProvider);
    expect(cleared.query, isEmpty);
    expect(cleared.categories, isEmpty);
    expect(cleared.favoritesOnly, isFalse);
    expect(cleared.visitedOnly, isFalse);
  });
}
