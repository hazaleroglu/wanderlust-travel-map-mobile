import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place_weather.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_weather_section.dart';

Map<String, Object?> _day(String date, int knots, String? rating) => {
      'date': date,
      'minC': 17,
      'maxC': 24,
      'symbol': 'lightrainshowers',
      'precipitationMm': 1.2,
      'windKnots': knots,
      'windFromDegrees': 315,
      'windRating': rating,
    };

final _json = {
  'placeId': 'plc_alacati',
  'forecast': [
    _day('2026-10-27', 18, 'good'),
    _day('2026-10-28', 8, 'weak'),
    _day('2026-10-29', 30, 'strong'),
  ],
  'bestPeriod': {
    'allYear': false,
    'months': [
      [6, 9],
    ],
  },
  'source': 'MET Norway',
};

class _FallbackContent extends AppContentController {
  @override
  Future<AppContent> build() async => AppContent.fallback;
}

void main() {
  test('parses the forecast, wind and best period', () {
    final weather = PlaceWeather.fromJson(_json);

    expect(weather.forecast, hasLength(3));
    expect(weather.forecast!.first.date, DateTime(2026, 10, 27));
    expect(weather.forecast!.first.windCompass, 'nw');
    expect(weather.forecast![1].windRating, WindRating.weak);
    expect(weather.showsWind, isTrue);
    expect(weather.bestMonths, [(6, 9)]);
  });

  test('works without a forecast', () {
    final weather = PlaceWeather.fromJson({
      'forecast': null,
      'bestPeriod': {'allYear': true},
    });

    expect(weather.forecast, isNull);
    expect(weather.hasBestPeriod, isTrue);
    expect(weather.showsWind, isFalse);
  });

  testWidgets('joins two best periods with spaced "ve"', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appContentProvider.overrideWith(_FallbackContent.new),
          placeWeatherProvider('plc_goreme').overrideWith(
            (ref) async => PlaceWeather.fromJson({
              'forecast': null,
              'bestPeriod': {
                'allYear': false,
                'months': [
                  [4, 6],
                  [9, 10],
                ],
              },
            }),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: PlaceWeatherSection(placeId: 'plc_goreme')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('En iyi dönem: Nisan – Haziran ve Eylül – Ekim'),
      findsOneWidget,
    );
  });

  testWidgets('shows days, wind labels and the best period', (tester) async {
    // A narrow phone: three wind columns must still fit.
    tester.view
      ..physicalSize = const Size(1125, 2436)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appContentProvider.overrideWith(_FallbackContent.new),
          placeWeatherProvider('plc_alacati')
              .overrideWith((ref) async => PlaceWeather.fromJson(_json)),
        ],
        child: const MaterialApp(
          home: Scaffold(body: PlaceWeatherSection(placeId: 'plc_alacati')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bugün'), findsOneWidget);
    expect(find.text('Çar'), findsOneWidget);
    expect(find.text('18 kn'), findsOneWidget);
    expect(find.text('33 km/sa'), findsOneWidget);
    expect(find.text("Kuzeybatı'dan"), findsNWidgets(3));
    expect(find.text('Uygun'), findsOneWidget);
    expect(find.text('Rüzgâr zayıf'), findsOneWidget);
    expect(find.text('Rüzgâr sert'), findsOneWidget);
    expect(find.text('En iyi dönem: Haziran – Eylül'), findsOneWidget);
    expect(find.text('Hava verisi: MET Norway'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
