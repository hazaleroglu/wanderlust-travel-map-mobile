import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place_weather.dart';

final placeWeatherProvider = FutureProvider.autoDispose
    .family<PlaceWeather, String>((ref, placeId) async {
  final response = await ref
      .watch(apiClientProvider)
      .get('/places/${Uri.encodeComponent(placeId)}/weather');
  return PlaceWeather.fromJson(response.data as Map<dynamic, dynamic>);
});

/// Three-day forecast, wind for wind-sensitive activities and the best time
/// to go. Shows nothing while loading or if the backend can't be reached.
class PlaceWeatherSection extends ConsumerWidget {
  const PlaceWeatherSection({required this.placeId, super.key});

  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final weather = ref.watch(placeWeatherProvider(placeId)).value;
    if (weather == null) return const SizedBox.shrink();
    final forecast = weather.forecast;
    if ((forecast == null || forecast.isEmpty) && !weather.hasBestPeriod) {
      return const SizedBox.shrink();
    }
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (forecast != null && forecast.isNotEmpty) ...[
            Row(
              children: [
                for (final (index, day) in forecast.indexed) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _DayTile(
                      day: day,
                      label: index == 0
                          ? content.text('weather.today')
                          : content.text('weather.weekday.${day.date.weekday}'),
                      content: content,
                    ),
                  ),
                ],
              ],
            ),
            if (weather.showsWind) ...[
              const SizedBox(height: 10),
              _WindCard(forecast: forecast, content: content),
            ],
          ],
          if (weather.hasBestPeriod) ...[
            const SizedBox(height: 10),
            _Panel(
              child: Row(
                children: [
                  const Icon(
                    Icons.event_available_rounded,
                    color: AppColors.green,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      content.format(
                        'weather.bestPeriod',
                        {'period': _periodText(weather, content)},
                      ),
                      style: AppTypography.bodyStrong,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (forecast != null && forecast.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              content.text('weather.source'),
              style: AppTypography.caption.copyWith(color: muted),
            ),
          ],
        ],
      ),
    );
  }

  static String _periodText(PlaceWeather weather, AppContent content) {
    if (weather.allYear) return content.text('weather.allYear');
    String month(int value) => content.text('weather.month.$value');
    return weather.bestMonths!
        .map(
          (range) => range.$1 == range.$2
              ? month(range.$1)
              : '${month(range.$1)} – ${month(range.$2)}',
        )
        // Content values arrive trimmed, so the spaces are added here.
        .join(' ${content.text('weather.periodJoin').trim()} ');
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: child,
      );
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.day,
    required this.label,
    required this.content,
  });

  final WeatherDay day;
  final String label;
  final AppContent content;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final (icon, color) = _symbolIcon(day.symbol);
    return _Panel(
      child: Column(
        children: [
          Text(label, style: AppTypography.label.copyWith(color: muted)),
          const SizedBox(height: 6),
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${day.maxC}° '),
                TextSpan(
                  text: '${day.minC}°',
                  style: TextStyle(color: muted),
                ),
              ],
            ),
            style: AppTypography.bodyStrong,
          ),
          if (day.precipitationMm >= .5)
            Text(
              content.format(
                'weather.rain',
                {'mm': content.number(day.precipitationMm, decimalDigits: 1)},
              ),
              style: AppTypography.caption.copyWith(color: AppColors.cyan),
            ),
        ],
      ),
    );
  }

  static (IconData, Color) _symbolIcon(String symbol) {
    if (symbol.contains('thunder')) {
      return (Icons.thunderstorm_rounded, AppColors.violet);
    }
    if (symbol.contains('snow') || symbol.contains('sleet')) {
      return (Icons.ac_unit_rounded, AppColors.textPrimary);
    }
    if (symbol.contains('rain')) return (Icons.grain_rounded, AppColors.cyan);
    if (symbol == 'fog') return (Icons.dehaze_rounded, AppColors.textSecondary);
    if (symbol == 'clearsky') return (Icons.wb_sunny_rounded, AppColors.gold);
    if (symbol == 'fair' || symbol == 'partlycloudy') {
      return (Icons.wb_cloudy_rounded, AppColors.gold);
    }
    return (Icons.cloud_rounded, AppColors.textSecondary);
  }
}

/// Wind per day with a direction arrow and, for the activity, whether it
/// suits (green), is too light (amber) or too strong (red).
class _WindCard extends StatelessWidget {
  const _WindCard({required this.forecast, required this.content});

  final List<WeatherDay> forecast;
  final AppContent content;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.air_rounded, size: 18, color: AppColors.cyan),
              const SizedBox(width: 6),
              Text(content.text('weather.wind'), style: AppTypography.label),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (index, day) in forecast.indexed) ...[
                if (index > 0) const SizedBox(width: 8),
                Expanded(child: _windDay(day, muted)),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            content.text('weather.windNote'),
            style: AppTypography.caption.copyWith(color: muted),
          ),
        ],
      ),
    );
  }

  Widget _windDay(WeatherDay day, Color muted) {
    final color = switch (day.windRating) {
      WindRating.good => AppColors.green,
      WindRating.weak => AppColors.gold,
      WindRating.strong => AppColors.coral,
      null => muted,
    };
    final label = switch (day.windRating) {
      WindRating.good => content.text('weather.windGood'),
      WindRating.weak => content.text('weather.windWeak'),
      WindRating.strong => content.text('weather.windStrong'),
      null => '',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // The arrow points where the wind blows to.
            Transform.rotate(
              angle: day.windFromDegrees * math.pi / 180,
              child: Icon(Icons.south_rounded, size: 16, color: muted),
            ),
            const SizedBox(width: 2),
            Flexible(
              child: Text(
                content.format('weather.knots', {'knots': day.windKnots}),
                style: AppTypography.bodyStrong,
              ),
            ),
          ],
        ),
        // Knots for the sailors, km/h for everyone else.
        Text(
          content.format('weather.kmh', {
            'kmh': (day.windKnots * 1.852).round(),
          }),
          style: AppTypography.caption,
        ),
        Text(
          // Where the wind comes from; the arrow shows where it blows to.
          content.text('weather.from.${day.windCompass}'),
          style: AppTypography.caption.copyWith(color: muted),
        ),
        const SizedBox(height: 5),
        Container(
          height: 4,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.caption.copyWith(color: color),
        ),
      ],
    );
  }
}
