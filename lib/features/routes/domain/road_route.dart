/// How a road route is travelled; sent to the backend as `profile`.
enum RouteTravelMode {
  driving,
  walking;

  static RouteTravelMode? fromWire(String? value) {
    for (final mode in values) {
      if (mode.name == value) return mode;
    }
    return null;
  }
}

class RoadRoutePoint {
  const RoadRoutePoint({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  Map<String, double> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
      };

  @override
  bool operator ==(Object other) =>
      other is RoadRoutePoint &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);
}

/// Identifies one road route request so screens showing the same route
/// share a single backend call.
class RoadRouteRequest {
  const RoadRouteRequest({required this.points, required this.mode});

  final List<RoadRoutePoint> points;
  final RouteTravelMode mode;

  @override
  bool operator ==(Object other) {
    if (other is! RoadRouteRequest ||
        other.mode != mode ||
        other.points.length != points.length) {
      return false;
    }
    for (var index = 0; index < points.length; index++) {
      if (other.points[index] != points[index]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(mode, Object.hashAll(points));
}

class RoadRouteSegment {
  const RoadRouteSegment(this.points);

  final List<RoadRoutePoint> points;
}

class RoadRoute {
  const RoadRoute({
    required this.segments,
    required this.distanceMeters,
    required this.durationSeconds,
  });

  final List<RoadRouteSegment> segments;
  final int distanceMeters;
  final int durationSeconds;
}
