enum WindRating { good, weak, strong }

/// One day of a place's forecast, summarised by the backend from MET Norway.
class WeatherDay {
  const WeatherDay({
    required this.date,
    required this.minC,
    required this.maxC,
    required this.symbol,
    required this.precipitationMm,
    required this.windKnots,
    required this.windFromDegrees,
    this.windRating,
  });

  factory WeatherDay.fromJson(Map<dynamic, dynamic> json) => WeatherDay(
        date: DateTime.parse(json['date'] as String),
        minC: (json['minC'] as num).round(),
        maxC: (json['maxC'] as num).round(),
        symbol: json['symbol']?.toString() ?? 'cloudy',
        precipitationMm: (json['precipitationMm'] as num?)?.toDouble() ?? 0,
        windKnots: (json['windKnots'] as num?)?.round() ?? 0,
        windFromDegrees: (json['windFromDegrees'] as num?)?.round() ?? 0,
        windRating: switch (json['windRating']) {
          'good' => WindRating.good,
          'weak' => WindRating.weak,
          'strong' => WindRating.strong,
          _ => null,
        },
      );

  /// Local date at the place.
  final DateTime date;
  final int minC;
  final int maxC;

  /// MET symbol without day/night, e.g. "partlycloudy", "lightrainshowers".
  final String symbol;
  final double precipitationMm;

  /// Strongest daytime wind.
  final int windKnots;
  final int windFromDegrees;

  /// Set only for wind-sensitive activities (kitesurf, diving, balloon…).
  final WindRating? windRating;

  /// Eight-point compass key for where the wind comes from: n, ne, e…
  String get windCompass =>
      _compass[((windFromDegrees % 360) / 45).round() % 8];

  static const _compass = ['n', 'ne', 'e', 'se', 's', 'sw', 'w', 'nw'];
}

/// The forecast (null when it couldn't be fetched) and when to go.
class PlaceWeather {
  const PlaceWeather({this.forecast, this.allYear = false, this.bestMonths});

  factory PlaceWeather.fromJson(Map<dynamic, dynamic> json) {
    final best = json['bestPeriod'] as Map?;
    return PlaceWeather(
      forecast: (json['forecast'] as List?)
          ?.map((day) => WeatherDay.fromJson(day as Map))
          .toList(growable: false),
      allYear: best?['allYear'] == true,
      bestMonths: (best?['months'] as List?)
          ?.map((range) => (range as List).cast<num>())
          .map((range) => (range[0].toInt(), range[1].toInt()))
          .toList(growable: false),
    );
  }

  final List<WeatherDay>? forecast;
  final bool allYear;

  /// Month ranges, 1–12; a range may wrap past December.
  final List<(int, int)>? bestMonths;

  bool get hasBestPeriod => allYear || (bestMonths?.isNotEmpty ?? false);
  bool get showsWind => forecast?.any((day) => day.windRating != null) ?? false;
}
