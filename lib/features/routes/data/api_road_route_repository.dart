import 'package:wanderlust_mobile/core/network/api_client.dart';
import 'package:wanderlust_mobile/features/routes/domain/road_route.dart';

class ApiRoadRouteRepository {
  const ApiRoadRouteRepository(this._api);

  final ApiClient _api;

  Future<RoadRoute> fetch(
    List<RoadRoutePoint> points, {
    RouteTravelMode mode = RouteTravelMode.driving,
  }) async {
    if (points.length < 2) {
      return const RoadRoute(
        segments: [],
        distanceMeters: 0,
        durationSeconds: 0,
      );
    }
    final response = await _api.post(
      '/routes/road-preview',
      data: {
        'points': points.map((point) => point.toJson()).toList(),
        'profile': mode.name,
      },
    );
    final json = Map<String, dynamic>.from(response.data as Map);
    final rawSegments = json['segments'] as List? ?? const [];
    var totalPointCount = 0;
    final segments = rawSegments
        .map((rawSegment) {
          final segment = Map<String, dynamic>.from(rawSegment as Map);
          final rawPoints = segment['points'] as List? ?? const [];
          totalPointCount += rawPoints.length;
          if (totalPointCount > 20000) {
            throw const FormatException('Route geometry is too large.');
          }
          return RoadRouteSegment(
            rawPoints.map((rawPoint) {
              final point = Map<String, dynamic>.from(rawPoint as Map);
              final latitude = (point['latitude'] as num).toDouble();
              final longitude = (point['longitude'] as num).toDouble();
              if (latitude < -90 ||
                  latitude > 90 ||
                  longitude < -180 ||
                  longitude > 180) {
                throw const FormatException('Invalid route coordinate.');
              }
              return RoadRoutePoint(latitude: latitude, longitude: longitude);
            }).toList(growable: false),
          );
        })
        .where((segment) => segment.points.length >= 2)
        .toList(growable: false);
    return RoadRoute(
      segments: segments,
      distanceMeters: (json['distanceMeters'] as num?)?.round() ?? 0,
      durationSeconds: (json['durationSeconds'] as num?)?.round() ?? 0,
    );
  }
}
