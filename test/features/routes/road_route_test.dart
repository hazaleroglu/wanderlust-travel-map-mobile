import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/routes/domain/road_route.dart';
import 'package:wanderlust_mobile/features/routes/presentation/day_route_preview_screen.dart';

void main() {
  const a = RoadRoutePoint(latitude: 41.0054, longitude: 28.9768);
  const b = RoadRoutePoint(latitude: 41.0084, longitude: 28.9779);

  test('identical requests are equal so screens share one route call', () {
    expect(
      const RoadRouteRequest(points: [a, b], mode: RouteTravelMode.walking),
      const RoadRouteRequest(points: [a, b], mode: RouteTravelMode.walking),
    );
    expect(
      const RoadRouteRequest(points: [a, b], mode: RouteTravelMode.walking)
          .hashCode,
      const RoadRouteRequest(points: [a, b], mode: RouteTravelMode.walking)
          .hashCode,
    );
  });

  test('mode and stop order make requests different', () {
    const walking =
        RoadRouteRequest(points: [a, b], mode: RouteTravelMode.walking);
    expect(
      walking,
      isNot(
        const RoadRouteRequest(points: [a, b], mode: RouteTravelMode.driving),
      ),
    );
    expect(
      walking,
      isNot(
        const RoadRouteRequest(points: [b, a], mode: RouteTravelMode.walking),
      ),
    );
  });

  test('parses stored travel modes', () {
    expect(RouteTravelMode.fromWire('walking'), RouteTravelMode.walking);
    expect(RouteTravelMode.fromWire('cycling'), isNull);
    expect(RouteTravelMode.fromWire(null), isNull);
  });

  test('formats distance and duration for the route summary', () {
    const english = AppContent(entries: {}, version: 'test', locale: 'en-US');
    expect(AppContent.fallback.distance(941), '941 m');
    expect(AppContent.fallback.distance(10307), '10 km');
    expect(AppContent.fallback.distance(4324), '4,3 km');
    expect(english.distance(4324), '4.3 km');
    expect(formatRouteDuration(678, AppContent.fallback), '12 dk');
    expect(formatRouteDuration(4980, AppContent.fallback), '1 sa 23 dk');
  });
}
