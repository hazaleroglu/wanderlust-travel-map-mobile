import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';
import 'package:wanderlust_mobile/features/routes/domain/smart_route.dart';
import 'package:wanderlust_mobile/features/routes/presentation/routes_controller.dart';
import 'package:wanderlust_mobile/features/routes/presentation/trip_plan_controller.dart';

final _testUserIdProvider =
    NotifierProvider<_TestUserIdNotifier, String?>(_TestUserIdNotifier.new);

class _TestUserIdNotifier extends Notifier<String?> {
  @override
  String? build() => 'user-a';

  void switchTo(String userId) => state = userId;
}

void main() {
  test('account switch clears user-scoped in-memory state', () {
    final container = ProviderContainer(
      overrides: [
        activeUserIdProvider.overrideWith(
          (ref) => ref.watch(_testUserIdProvider),
        ),
      ],
    );
    addTearDown(container.dispose);

    final filters = container.read(placeFiltersProvider.notifier);
    filters.toggleFavorites();
    filters.toggleCategory(PlaceCategory.museum);
    container.read(routeStartProvider.notifier).select(
          const RouteStart(
            name: 'Previous account location',
            latitude: 41,
            longitude: 29,
          ),
        );
    container.read(selectedTripDayProvider.notifier).select('user-a-day');

    expect(container.read(placeFiltersProvider).favoritesOnly, isTrue);
    expect(container.read(routeStartProvider), isNotNull);
    expect(container.read(selectedTripDayProvider), 'user-a-day');

    container.read(_testUserIdProvider.notifier).switchTo('user-b');

    expect(container.read(placeFiltersProvider), const PlaceFilters());
    expect(container.read(routeStartProvider), isNull);
    expect(container.read(selectedTripDayProvider), isNull);
  });
}
