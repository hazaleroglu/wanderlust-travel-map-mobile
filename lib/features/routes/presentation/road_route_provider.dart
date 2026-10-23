import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/database/database_provider.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/routes/data/api_road_route_repository.dart';
import 'package:wanderlust_mobile/features/routes/domain/road_route.dart';

final roadRouteRepositoryProvider = Provider<ApiRoadRouteRepository>(
  (ref) => ApiRoadRouteRepository(ref.watch(apiClientProvider)),
);

/// Road geometry for a set of stops and travel mode. Screens that show the
/// same route share one request.
final roadRouteProvider =
    FutureProvider.autoDispose.family<RoadRoute, RoadRouteRequest>(
  (ref, request) => ref
      .watch(roadRouteRepositoryProvider)
      .fetch(request.points, mode: request.mode),
);

/// The travel mode chosen for route previews, remembered on the device.
final routeTravelModeProvider =
    NotifierProvider<RouteTravelModeNotifier, RouteTravelMode>(
  RouteTravelModeNotifier.new,
);

class RouteTravelModeNotifier extends Notifier<RouteTravelMode> {
  static const _storageKey = 'routes.travelMode';
  var _chosenThisSession = false;

  @override
  RouteTravelMode build() {
    unawaited(_restore());
    return RouteTravelMode.driving;
  }

  Future<void> _restore() async {
    try {
      final saved = await ref.read(databaseProvider).metadataValue(_storageKey);
      final mode = RouteTravelMode.fromWire(saved);
      if (mode != null && ref.mounted && !_chosenThisSession) state = mode;
    } on Object {
      // Falling back to driving is fine when the preference cannot be read.
    }
  }

  Future<void> select(RouteTravelMode mode) async {
    _chosenThisSession = true;
    state = mode;
    try {
      await ref.read(databaseProvider).setMetadataValue(_storageKey, mode.name);
    } on Object {
      // The choice still applies for this session.
    }
  }
}
