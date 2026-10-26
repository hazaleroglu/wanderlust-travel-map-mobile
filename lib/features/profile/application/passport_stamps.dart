import 'package:wanderlust_mobile/core/countries/countries.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';

/// Passport inks; each country keeps the same one (web uses the same list).
const _inks = [
  0xFF4338CA,
  0xFFB91C1C,
  0xFF1D4ED8,
  0xFF047857,
  0xFF92400E,
  0xFF0F766E,
  0xFF6D28D9,
  0xFFC2410C,
];

/// A passport stamp for a visited country (`IT`).
class PassportStamp {
  const PassportStamp({
    required this.key,
    required this.label,
    required this.badge,
    required this.colorValue,
    this.firstVisit,
    this.firstPlace,
  });

  final String key;

  /// Name printed on the stamp, e.g. "İTALYA".
  final String label;

  /// ISO country code.
  final String badge;
  final int colorValue;
  final DateTime? firstVisit;
  final String? firstPlace;

  /// Stable per stamp, so a stamp always sits at the same slight angle.
  double get tiltDegrees =>
      (key.codeUnits.fold(7, (a, b) => a * 31 + b) % 19) - 9.0;

  /// 0 round, 1 square, 2 arched: varied but stable per stamp.
  int get shape => key.codeUnits.fold(3, (a, b) => a + b) % 3;
}

/// Uppercase with Turkish casing (i → İ) for Turkish text.
String stampCase(String value, String locale) => locale.startsWith('tr')
    ? value.replaceAll('i', 'İ').toUpperCase()
    : value.toUpperCase();

int stampInk(String key) =>
    _inks[key.codeUnits.fold(0, (a, b) => a + b) % _inks.length];

/// Earned stamps: one per country with a visited place, dated by the
/// earliest visit there (newest first).
List<PassportStamp> earnedStamps(
  Iterable<Place> places, {
  required String locale,
  Map<String, DateTime> visitedDates = const {},
}) {
  final first = <String, ({Place place, DateTime? at})>{};
  for (final place in places) {
    if (!place.isVisited) continue;
    final country = place.countryCode.toUpperCase();
    if (country.length != 2) continue;
    final at = visitedDates[place.id];
    final current = first[country];
    if (current == null ||
        (at != null && (current.at == null || at.isBefore(current.at!)))) {
      first[country] = (place: place, at: at);
    }
  }

  return [
    for (final MapEntry(:key, :value) in first.entries)
      PassportStamp(
        key: key,
        label: stampCase(countryByCode(key)?.name(locale) ?? key, locale),
        badge: key,
        colorValue: stampInk(key),
        firstVisit: value.at,
        firstPlace: value.place.name,
      ),
  ]..sort((a, b) {
      final left = a.firstVisit, right = b.firstVisit;
      if (left == null || right == null) return a.key.compareTo(b.key);
      return right.compareTo(left);
    });
}
