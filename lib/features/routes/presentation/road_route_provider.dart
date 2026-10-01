import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/routes/data/api_road_route_repository.dart';

final roadRouteRepositoryProvider = Provider<ApiRoadRouteRepository>(
  (ref) => ApiRoadRouteRepository(ref.watch(apiClientProvider)),
);
