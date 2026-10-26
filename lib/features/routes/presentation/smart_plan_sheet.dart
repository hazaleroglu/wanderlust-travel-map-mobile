import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/core/network/api_error_localizer.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/nearby_places_sheet.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';
import 'package:wanderlust_mobile/features/routes/presentation/trip_plan_controller.dart';

enum PlanPace {
  relaxed(3),
  balanced(4),
  packed(6);

  const PlanPace(this.stopsPerDay);

  final int stopsPerDay;
}

/// The first of [taken] that a plan starting on [start] and lasting [days]
/// would land on, or null when the whole range is free.
DateTime? firstDateClash(Set<DateTime> taken, DateTime start, int days) {
  for (var offset = 0; offset < days; offset++) {
    final date = DateTime(start.year, start.month, start.day + offset);
    if (taken.contains(date)) return date;
  }
  return null;
}

/// A day of a generated plan, as returned by the API.
typedef GeneratedDay = ({List<String> placeIds, double totalKm});

class GeneratedPlan {
  const GeneratedPlan({required this.label, required this.days});

  factory GeneratedPlan.fromJson(Map<String, dynamic> json) => GeneratedPlan(
        label: (json['destination'] as Map<String, dynamic>)['label'] as String,
        days: [
          for (final day in json['days'] as List<dynamic>)
            (
              placeIds:
                  ((day as Map<String, dynamic>)['placeIds'] as List<dynamic>)
                      .cast<String>(),
              totalKm: (day['totalKm'] as num).toDouble(),
            ),
        ],
      );

  final String label;
  final List<GeneratedDay> days;

  int get placeCount =>
      days.fold(0, (total, day) => total + day.placeIds.length);
}

/// "Akıllı plan": the user names a destination, a length and a pace; the API
/// suggests a day-by-day plan they can preview and add to their trip.
Future<void> showSmartPlanSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _SmartPlanSheet(),
    );

class _SmartPlanSheet extends ConsumerStatefulWidget {
  const _SmartPlanSheet();

  @override
  ConsumerState<_SmartPlanSheet> createState() => _SmartPlanSheetState();
}

class _SmartPlanSheetState extends ConsumerState<_SmartPlanSheet> {
  final _destination = TextEditingController();
  var _days = 3;
  var _pace = PlanPace.balanced;
  DateTime? _startDate;
  var _busy = false;
  GeneratedPlan? _plan;

  @override
  void dispose() {
    _destination.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .88,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            20 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: _plan == null
              ? _buildForm(context, content)
              : _buildPreview(context, content, _plan!),
        ),
      ),
    );
  }

  /// Dates the trip plan already uses; generated days can't land on them.
  Set<DateTime> get _takenDates => {
        for (final day in ref.read(tripPlanProvider).value ?? <TripPlanDay>[])
          if (day.plannedDate case final date?)
            DateTime(date.year, date.month, date.day),
      };

  DateTime? _clashFor(DateTime start, int days) =>
      firstDateClash(_takenDates, start, days);

  Widget _buildForm(BuildContext context, AppContent content) {
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    final suggestions = _destinationSuggestions(_destination.text);
    final clash = _startDate == null ? null : _clashFor(_startDate!, _days);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '✨ ${content.text('smartPlan.title')}',
          style: AppTypography.sectionTitle,
        ),
        const SizedBox(height: 4),
        Text(
          content.text('smartPlan.subtitle'),
          style: AppTypography.supporting.copyWith(color: secondary),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _destination,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: content.text('smartPlan.destination'),
            hintText: content.text('smartPlan.destinationHint'),
            prefixIcon: const Icon(Icons.place_outlined),
          ),
          onChanged: (_) => setState(() {}),
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final city in suggestions)
                ActionChip(
                  label: Text(city),
                  onPressed: () => setState(() => _destination.text = city),
                ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        Text(content.text('smartPlan.days'), style: AppTypography.label),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            for (var day = 1; day <= 7; day++)
              ChoiceChip(
                label: Text('$day'),
                selected: _days == day,
                onSelected: (_) => setState(() => _days = day),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(content.text('smartPlan.pace'), style: AppTypography.label),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final pace in PlanPace.values)
              ChoiceChip(
                label: Text(content.text('smartPlan.pace.${pace.name}')),
                selected: _pace == pace,
                onSelected: (_) => setState(() => _pace = pace),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(content.text('smartPlan.startDate'), style: AppTypography.label),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_rounded, size: 18),
                label: Text(
                  _startDate == null
                      ? content.text('smartPlan.noDate')
                      : MaterialLocalizations.of(context)
                          .formatMediumDate(_startDate!),
                ),
              ),
            ),
            if (_startDate != null)
              IconButton(
                tooltip: content.text('map.clearSearch'),
                onPressed: () => setState(() => _startDate = null),
                icon: const Icon(Icons.close_rounded),
              ),
          ],
        ),
        if (clash != null) ...[
          const SizedBox(height: 6),
          Text(
            content.format('smartPlan.dateTaken', {
              'date': MaterialLocalizations.of(context).formatMediumDate(clash),
            }),
            style: AppTypography.caption.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed:
                _busy || _destination.text.trim().length < 2 || clash != null
                    ? null
                    : () => _generate(content),
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome_rounded),
            label: Text(content.text('smartPlan.generate')),
          ),
        ),
      ],
    );
  }

  Widget _buildPreview(
    BuildContext context,
    AppContent content,
    GeneratedPlan plan,
  ) {
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    final byId = {
      for (final place in ref.watch(allPlacesProvider).value ?? <Place>[])
        place.id: place,
    };
    final lighter = plan.placeCount < _days * _pace.stopsPerDay;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          content.format('smartPlan.previewTitle', {
            'destination': plan.label,
            'days': plan.days.length,
          }),
          style: AppTypography.sectionTitle,
        ),
        const SizedBox(height: 4),
        Text(
          lighter
              ? content.format('smartPlan.lighter', {'count': plan.placeCount})
              : content.text('smartPlan.previewSubtitle'),
          style: AppTypography.supporting.copyWith(color: secondary),
        ),
        const SizedBox(height: 14),
        for (final (index, day) in plan.days.indexed) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  content.format('smartPlan.dayTitle', {
                    'day': index + 1,
                    'distance': content.distance((day.totalKm * 1000).round()),
                  }),
                  style: AppTypography.bodyStrong.copyWith(
                    color: AppColors.cyan,
                  ),
                ),
                for (final (stop, id) in day.placeIds.indexed)
                  if (byId[id] case final place?)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox.square(
                          dimension: 40,
                          child: PlaceThumbnail(place: place),
                        ),
                      ),
                      title: Text(
                        '${stop + 1}. ${place.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyStrong,
                      ),
                      subtitle: Text(
                        '${place.category.emoji} ${place.category.label(content)}'
                        ' · ${place.city}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _busy ? null : () => setState(() => _plan = null),
                child: Text(content.text('smartPlan.edit')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: _busy ? null : () => _apply(content, plan),
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.playlist_add_check_rounded),
                label: Text(content.text('smartPlan.apply')),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Up to five catalog towns that start with what the user typed.
  List<String> _destinationSuggestions(String text) {
    final query = text.trim().toLowerCase();
    if (query.length < 2) return const [];
    final towns = <String>{};
    for (final place in ref.read(allPlacesProvider).value ?? const <Place>[]) {
      final town = place.city.split(',').first.trim();
      if (town.toLowerCase().startsWith(query) && town.toLowerCase() != query) {
        towns.add(town);
      }
      if (towns.length == 5) break;
    }
    return towns.toList();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Only offer start dates whose whole range is still free in the plan.
    bool free(DateTime date) => _clashFor(date, _days) == null;
    var initial = _startDate ?? today;
    for (var step = 0; !free(initial) && step < 730; step++) {
      initial = DateTime(initial.year, initial.month, initial.day + 1);
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 730)),
      // A fully booked two years is unlikely, but the picker must never be
      // opened on a date its own predicate rejects.
      selectableDayPredicate: free(initial) ? free : null,
    );
    if (picked != null && mounted) setState(() => _startDate = picked);
  }

  Future<void> _generate(AppContent content) async {
    setState(() => _busy = true);
    try {
      final response = await ref.read(apiClientProvider).post(
        '/me/trip-plan/generate',
        data: <String, dynamic>{
          'destination': _destination.text.trim(),
          'days': _days,
          'pace': _pace.name,
        },
      );
      if (!mounted) return;
      setState(
        () => _plan =
            GeneratedPlan.fromJson(response.data as Map<String, dynamic>),
      );
    } catch (error) {
      if (!mounted) return;
      showAppNotice(
        context,
        localizedError(error, content),
        tone: AppNoticeTone.error,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _apply(AppContent content, GeneratedPlan plan) async {
    setState(() => _busy = true);
    try {
      await ref.read(tripPlanProvider.notifier).applyGenerated(
        [
          for (final (index, day) in plan.days.indexed)
            (
              name: content.format('smartPlan.dayName', {
                'destination': plan.label,
                'day': index + 1,
              }),
              placeIds: day.placeIds,
            ),
        ],
        startDate: _startDate,
      );
      if (!mounted) return;
      // Notices live in the root overlay, so this one outlives the sheet.
      showAppNotice(
        context,
        content.format('smartPlan.applied', {'destination': plan.label}),
        tone: AppNoticeTone.success,
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showAppNotice(
        context,
        localizedError(error, content),
        tone: AppNoticeTone.error,
      );
    }
  }
}
