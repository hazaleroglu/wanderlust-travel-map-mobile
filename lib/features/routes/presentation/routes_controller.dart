import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';
import 'package:wanderlust_mobile/features/routes/application/route_generator.dart';
import 'package:wanderlust_mobile/features/routes/domain/smart_route.dart';

class RouteStartNotifier extends Notifier<RouteStart?> {
  @override
  RouteStart? build() {
    ref.watch(activeUserIdProvider);
    return null;
  }

  void select(RouteStart value) => state = value;

  void reset() => state = build();
}

final routeStartProvider = NotifierProvider<RouteStartNotifier, RouteStart?>(
  RouteStartNotifier.new,
);

final smartRoutesProvider = Provider<AsyncValue<List<SmartTravelRoute>>>((ref) {
  final start = ref.watch(routeStartProvider);
  final content = ref.watch(appContentProvider).valueOrFallback;
  if (start == null) return const AsyncData([]);
  final localizedStart = start.isCurrentLocation
      ? RouteStart(
          name: content.text('routes.currentLocationName'),
          latitude: start.latitude,
          longitude: start.longitude,
          isCurrentLocation: true,
        )
      : start;
  return ref.watch(allPlacesProvider).whenData(
        (places) =>
            const RouteGenerator().generate(places, localizedStart, content),
      );
});
