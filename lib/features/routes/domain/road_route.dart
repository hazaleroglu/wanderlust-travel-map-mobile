class RoadRoutePoint {
  const RoadRoutePoint({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  Map<String, double> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
      };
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
