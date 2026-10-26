import 'package:wanderlust_mobile/core/countries/countries.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/profile/application/turkey_provinces.dart';

/// Turkey's seven geographic regions; each gives its stamps an ink colour.
enum TurkeyRegion {
  marmara(0xFFB91C1C),
  ege(0xFF1D4ED8),
  akdeniz(0xFF047857),
  icAnadolu(0xFF92400E),
  karadeniz(0xFF0F766E),
  doguAnadolu(0xFF6D28D9),
  guneydogu(0xFFC2410C);

  const TurkeyRegion(this.colorValue);

  final int colorValue;
}

/// Plate number → region.
const _regionPlates = <TurkeyRegion, List<int>>{
  TurkeyRegion.marmara: [10, 11, 16, 17, 22, 34, 39, 41, 54, 59, 77],
  TurkeyRegion.ege: [3, 9, 20, 35, 43, 45, 48, 64],
  TurkeyRegion.akdeniz: [1, 7, 15, 31, 32, 33, 46, 80],
  TurkeyRegion.icAnadolu: [6, 18, 26, 38, 40, 42, 50, 51, 58, 66, 68, 70, 71],
  TurkeyRegion.karadeniz: [
    5, 8, 14, 19, 28, 29, 37, 52, 53, 55, 57, 60, 61, 67, 69, 74, 78, 81, //
  ],
  TurkeyRegion.doguAnadolu: [
    4,
    12,
    13,
    23,
    24,
    25,
    30,
    36,
    44,
    49,
    62,
    65,
    75,
    76,
  ],
  TurkeyRegion.guneydogu: [2, 21, 27, 47, 56, 63, 72, 73, 79],
};

TurkeyRegion regionOfProvince(String code) {
  final plate = int.parse(code.substring(3));
  return _regionPlates.entries
      .firstWhere((entry) => entry.value.contains(plate))
      .key;
}

int provinceCountInRegion(TurkeyRegion region) => _regionPlates[region]!.length;

enum StampKind { province, country }

/// A passport stamp for a province (`TR-48`) or a country (`IT`).
class PassportStamp {
  const PassportStamp({
    required this.key,
    required this.kind,
    required this.label,
    required this.badge,
    required this.colorValue,
    this.firstVisit,
    this.firstPlace,
    this.region,
  });

  final String key;
  final StampKind kind;

  /// Name printed on the stamp, e.g. "MUĞLA".
  final String label;

  /// Plate number for provinces, ISO code for countries.
  final String badge;
  final int colorValue;
  final DateTime? firstVisit;
  final String? firstPlace;
  final TurkeyRegion? region;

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

/// Country stamps are indigo; provinces take their region's ink.
const _countryInk = 0xFF4338CA;

/// Earned stamps: one per province and per country with a visited place,
/// dated by the earliest visit there (newest first).
List<PassportStamp> earnedStamps(
  Iterable<Place> places, {
  required String locale,
  Map<String, DateTime> visitedDates = const {},
}) {
  final provinces = TurkeyProvinces.instance;
  final first = <String, ({Place place, DateTime? at})>{};
  void consider(String key, Place place) {
    final at = visitedDates[place.id];
    final current = first[key];
    if (current == null ||
        (at != null && (current.at == null || at.isBefore(current.at!)))) {
      first[key] = (place: place, at: at);
    }
  }

  for (final place in places) {
    if (!place.isVisited) continue;
    final country = place.countryCode.toUpperCase();
    if (country.length == 2) consider(country, place);
    final province = provinces.provinceCodeFor(place);
    if (province != null) consider(province, place);
  }

  final stamps = [
    for (final MapEntry(:key, :value) in first.entries)
      if (key.startsWith('TR-'))
        PassportStamp(
          key: key,
          kind: StampKind.province,
          label: stampCase(provinces.byCode(key)!.name, 'tr'),
          badge: key.substring(3),
          colorValue: regionOfProvince(key).colorValue,
          region: regionOfProvince(key),
          firstVisit: value.at,
          firstPlace: value.place.name,
        )
      else
        PassportStamp(
          key: key,
          kind: StampKind.country,
          label: stampCase(countryByCode(key)?.name(locale) ?? key, locale),
          badge: key,
          colorValue: _countryInk,
          firstVisit: value.at,
          firstPlace: value.place.name,
        ),
  ]..sort((a, b) {
      final left = a.firstVisit, right = b.firstVisit;
      if (left == null || right == null) return a.key.compareTo(b.key);
      return right.compareTo(left);
    });
  return stamps;
}

/// All 81 provinces as stamps; unearned ones carry no date.
List<PassportStamp> provinceSlots(List<PassportStamp> earned) {
  final byKey = {for (final stamp in earned) stamp.key: stamp};
  return [
    for (final province in TurkeyProvinces.instance.provinces)
      byKey[province.code] ??
          PassportStamp(
            key: province.code,
            kind: StampKind.province,
            label: stampCase(province.name, 'tr'),
            badge: province.code.substring(3),
            colorValue: regionOfProvince(province.code).colorValue,
            region: regionOfProvince(province.code),
          ),
  ]..sort((a, b) => a.badge.compareTo(b.badge));
}
