import 'dart:convert';
import 'dart:math' as math;

import 'package:countries_world_map/countries_world_map.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';

/// One of Turkey's 81 provinces, with its outline in the map's 0–1 space.
class TurkeyProvince {
  const TurkeyProvince({
    required this.code,
    required this.name,
    required this.rings,
  });

  /// ISO 3166-2 code used by the map, e.g. `TR-48`.
  final String code;
  final String name;
  final List<List<math.Point<double>>> rings;
}

/// The map file spells two names without Turkish letters.
const _nameFixes = {'TR-04': 'Ağrı', 'TR-76': 'Iğdır'};

/// Short forms that show up in place cities ("Kaş, Antep").
const _aliases = {
  'afyon': 'TR-03',
  'antep': 'TR-27',
  'urfa': 'TR-63',
  'maras': 'TR-46',
  'icel': 'TR-33',
};

/// Places further than this (in map units) from every outline are offshore
/// spots that belong to no province.
const _maxCoastDistance = 12.0;

class TurkeyProvinces {
  TurkeyProvinces._(
    this.provinces,
    this._width,
    this._height,
    this._west,
    this._north,
    this._east,
    this._south,
  );

  factory TurkeyProvinces.fromMap() {
    final map = jsonDecode(SMapTurkey.instructions) as Map<String, dynamic>;
    final [west, north] = _pair(map['g']['a'] as String);
    final [east, south] = _pair(map['g']['b'] as String);
    final provinces = [
      for (final item in map['i'] as List<dynamic>)
        TurkeyProvince(
          code: item['u'] as String,
          name: _nameFixes[item['u']] ?? item['n'] as String,
          rings: _rings((item['i'] as List<dynamic>).cast<String>()),
        ),
    ];
    return TurkeyProvinces._(
      provinces,
      (map['w'] as num).toDouble(),
      (map['h'] as num).toDouble(),
      west,
      north,
      east,
      south,
    );
  }

  static final instance = TurkeyProvinces.fromMap();

  final List<TurkeyProvince> provinces;
  final double _width;
  final double _height;
  final double _west;
  final double _north;
  final double _east;
  final double _south;

  late final Map<String, TurkeyProvince> _byCode = {
    for (final province in provinces) province.code: province,
  };
  late final Map<String, String> _byName = {
    for (final province in provinces) normalize(province.name): province.code,
    ..._aliases,
  };

  TurkeyProvince? byCode(String code) => _byCode[code];

  /// The province a Turkish place is in, or null for other countries and
  /// offshore spots. A province named in the place's city ("Milas, Muğla")
  /// wins over the simplified outlines, which blur borders.
  String? provinceCodeFor(Place place) {
    if (place.countryCode.toUpperCase() != 'TR') return null;
    final words = normalize(place.city).split(' ');
    String? named;
    for (final word in words) {
      named = _byName[word] ?? named;
    }
    return named ?? _locate(place.latitude, place.longitude);
  }

  /// Visited place count per province code.
  Map<String, int> visitedCounts(Iterable<Place> places) {
    final counts = <String, int>{};
    for (final place in places) {
      if (!place.isVisited) continue;
      final code = provinceCodeFor(place);
      if (code != null) counts[code] = (counts[code] ?? 0) + 1;
    }
    return counts;
  }

  String? _locate(double latitude, double longitude) {
    final point = math.Point(
      (longitude - _west) / (_east - _west),
      (_north - latitude) / (_north - _south),
    );
    for (final province in provinces) {
      if (province.rings.any((ring) => _contains(ring, point))) {
        return province.code;
      }
    }
    String? nearest;
    var best = double.infinity;
    for (final province in provinces) {
      for (final ring in province.rings) {
        for (var i = 0; i < ring.length; i++) {
          final distance =
              _segmentDistance(point, ring[i], ring[(i + 1) % ring.length]);
          if (distance < best) {
            best = distance;
            nearest = province.code;
          }
        }
      }
    }
    return best <= _maxCoastDistance ? nearest : null;
  }

  bool _contains(List<math.Point<double>> ring, math.Point<double> point) {
    var inside = false;
    for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      final a = ring[i];
      final b = ring[j];
      if ((a.y > point.y) != (b.y > point.y) &&
          point.x < (b.x - a.x) * (point.y - a.y) / (b.y - a.y) + a.x) {
        inside = !inside;
      }
    }
    return inside;
  }

  /// Distance in map units, so the coast tolerance does not depend on shape.
  double _segmentDistance(
    math.Point<double> p,
    math.Point<double> a,
    math.Point<double> b,
  ) {
    final px = p.x * _width, py = p.y * _height;
    final ax = a.x * _width, ay = a.y * _height;
    final dx = b.x * _width - ax, dy = b.y * _height - ay;
    final length = dx * dx + dy * dy;
    final t = length == 0
        ? 0.0
        : (((px - ax) * dx + (py - ay) * dy) / length).clamp(0.0, 1.0);
    final x = ax + t * dx - px, y = ay + t * dy - py;
    return math.sqrt(x * x + y * y);
  }

  static List<double> _pair(String value) =>
      value.split(',').map(double.parse).toList(growable: false);

  static List<List<math.Point<double>>> _rings(List<String> commands) {
    final rings = <List<math.Point<double>>>[];
    var current = <math.Point<double>>[];
    for (final command in commands) {
      // The map data closes paths with a bare "c" (or "z").
      final kind = command[0].toLowerCase();
      if (kind == 'z' || kind == 'c') {
        if (current.isNotEmpty) rings.add(current);
        current = [];
        continue;
      }
      if (kind == 'm' && current.isNotEmpty) {
        rings.add(current);
        current = [];
      }
      final [x, y] = _pair(command.substring(1));
      current.add(math.Point(x, y));
    }
    if (current.isNotEmpty) rings.add(current);
    return rings;
  }

  /// Lowercase ASCII words, matching the catalog's search text.
  static String normalize(String value) => value
      .toLowerCase()
      .replaceAll('ı', 'i')
      .replaceAll('İ', 'i')
      .replaceAll('i̇', 'i')
      .replaceAll('ş', 's')
      .replaceAll('ğ', 'g')
      .replaceAll('ç', 'c')
      .replaceAll('ö', 'o')
      .replaceAll('ü', 'u')
      .replaceAll(RegExp('[^a-z0-9]+'), ' ')
      .trim();
}
