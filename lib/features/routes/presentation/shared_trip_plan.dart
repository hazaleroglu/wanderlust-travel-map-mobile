import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/core/network/api_client.dart';
import 'package:wanderlust_mobile/core/network/api_error_localizer.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_details_sheet.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';

final _slugPattern = RegExp(r'^[a-km-zA-HJ-NP-Z2-9]{10}$');

/// Extracts a shared plan slug from `wanderlust://plan/<slug>`,
/// `https://wanderlusttravelguide.com/plan/?p=<slug>` or `/plan/<slug>`.
String? sharedPlanSlugFromUri(Uri uri) {
  String? candidate;
  if (uri.scheme == 'wanderlust' && uri.host == 'plan') {
    candidate = uri.pathSegments.isEmpty ? null : uri.pathSegments.first;
  } else if ((uri.scheme == 'https' || uri.scheme == 'http') &&
      (uri.host == 'wanderlusttravelguide.com' ||
          uri.host == 'www.wanderlusttravelguide.com') &&
      uri.pathSegments.isNotEmpty &&
      uri.pathSegments.first == 'plan') {
    candidate = uri.queryParameters['p'] ??
        (uri.pathSegments.length > 1 ? uri.pathSegments[1] : null);
  }
  return candidate != null && _slugPattern.hasMatch(candidate)
      ? candidate
      : null;
}

class SharedTripPlanStop {
  const SharedTripPlanStop({
    required this.id,
    required this.name,
    required this.city,
    required this.category,
    this.thumbnailUrl,
  });

  factory SharedTripPlanStop.fromJson(Map<String, dynamic> json) =>
      SharedTripPlanStop(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        city: json['city'] as String? ?? '',
        category: PlaceCategory.fromWire(json['category'] as String? ?? ''),
        thumbnailUrl: json['thumbnailUrl'] as String?,
      );

  final String id;
  final String name;
  final String city;
  final PlaceCategory category;
  final String? thumbnailUrl;
}

class SharedTripPlanDay {
  const SharedTripPlanDay({
    required this.name,
    required this.stops,
    this.plannedDate,
  });

  factory SharedTripPlanDay.fromJson(Map<String, dynamic> json) =>
      SharedTripPlanDay(
        name: json['name'] as String? ?? '',
        plannedDate: _parseDate(json['plannedDate'] as String?),
        stops: (json['places'] as List<dynamic>? ?? const [])
            .map(
              (item) =>
                  SharedTripPlanStop.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  final String name;
  final DateTime? plannedDate;
  final List<SharedTripPlanStop> stops;

  /// A calendar day, kept in local time so it is never shifted by a zone.
  static DateTime? _parseDate(String? value) {
    final parts = value?.split('-').map(int.tryParse).toList();
    if (parts == null || parts.length != 3 || parts.contains(null)) {
      return null;
    }
    return DateTime(parts[0]!, parts[1]!, parts[2]!);
  }

  /// Automatic names ("4. Gün") count the owner's days, including empty
  /// ones that are not shared, so they are renumbered by [position] in the
  /// reader's language.
  String displayName(AppContent content, int position) {
    final automatic =
        RegExp(r'^\d+\.\s*(Gün|Day)$|^Day\s+\d+$', caseSensitive: false)
            .hasMatch(name.trim());
    return automatic
        ? content.format('routes.myPlan.dayName', {'day': position + 1})
        : name;
  }
}

class SharedTripPlan {
  const SharedTripPlan({required this.ownerName, required this.days});

  factory SharedTripPlan.fromJson(Map<String, dynamic> json) => SharedTripPlan(
        ownerName: json['ownerName'] as String? ?? '',
        days: (json['days'] as List<dynamic>? ?? const [])
            .map(
              (item) =>
                  SharedTripPlanDay.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  final String ownerName;
  final List<SharedTripPlanDay> days;
}

/// Thrown when a link was revoked or never existed.
class SharedTripPlanNotFound implements Exception {
  const SharedTripPlanNotFound();
}

final sharedTripPlanProvider =
    FutureProvider.autoDispose.family<SharedTripPlan, String>(
  (ref, slug) async {
    final locale = ref.watch(appContentProvider).valueOrFallback.locale;
    try {
      final response = await ref.read(apiClientProvider).get(
            '/shared-plans/$slug?locale=$locale',
            authenticated: false,
          );
      return SharedTripPlan.fromJson(response.data as Map<String, dynamic>);
    } on ApiException catch (error) {
      if (error.statusCode == 404) throw const SharedTripPlanNotFound();
      rethrow;
    }
  },
  // A missing plan will not appear by retrying; errors show at once.
  retry: (_, __) => null,
);

/// Opens the sheet that creates, shares and revokes the plan link.
Future<void> showTripPlanShareSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _TripPlanShareSheet(),
    );

class _TripPlanShareSheet extends ConsumerStatefulWidget {
  const _TripPlanShareSheet();

  @override
  ConsumerState<_TripPlanShareSheet> createState() =>
      _TripPlanShareSheetState();
}

class _TripPlanShareSheetState extends ConsumerState<_TripPlanShareSheet> {
  String? _url;
  Object? _error;
  var _busy = true;

  @override
  void initState() {
    super.initState();
    _createLink();
  }

  Future<void> _createLink() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final response =
          await ref.read(apiClientProvider).post('/me/trip-plan/share');
      final url = (response.data as Map<String, dynamic>)['url'] as String;
      if (mounted) setState(() => _url = url);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share(AppContent content, String url) async {
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        text: content.format('routes.share.message', {'url': url}),
        sharePositionOrigin:
            box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  Future<void> _copy(AppContent content, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    showAppNotice(
      context,
      content.text('routes.share.copied'),
      tone: AppNoticeTone.success,
    );
  }

  Future<void> _revoke(AppContent content) async {
    setState(() => _busy = true);
    try {
      await ref.read(apiClientProvider).delete('/me/trip-plan/share');
      if (!mounted) return;
      showAppNotice(
        context,
        content.text('routes.share.revoked'),
        tone: AppNoticeTone.info,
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

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final theme = Theme.of(context);
    final url = _url;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              content.text('routes.share.title'),
              style: AppTypography.sectionTitle,
            ),
            const SizedBox(height: 6),
            Text(
              content.text('routes.share.description'),
              style: AppTypography.body.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            if (_error != null)
              Text(
                localizedError(_error!, content),
                style: AppTypography.body.copyWith(color: AppColors.coral),
              )
            else
              DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.link_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: url == null
                            ? const LinearProgressIndicator()
                            : Text(
                                url,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodyStrong,
                              ),
                      ),
                      IconButton(
                        tooltip: content.text('routes.share.copy'),
                        onPressed:
                            url == null ? null : () => _copy(content, url),
                        icon: const Icon(Icons.copy_rounded),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            if (_error != null)
              FilledButton.icon(
                onPressed: _busy ? null : _createLink,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(content.text('routes.share.retry')),
              )
            else
              FilledButton.icon(
                onPressed:
                    url == null || _busy ? null : () => _share(content, url),
                icon: const Icon(Icons.ios_share_rounded),
                label: Text(content.text('routes.share.action')),
              ),
            if (url != null) ...[
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: _busy ? null : () => _revoke(content),
                style: TextButton.styleFrom(foregroundColor: AppColors.coral),
                icon: const Icon(Icons.link_off_rounded),
                label: Text(content.text('routes.share.revoke')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Read-only view of someone else's plan, opened from a shared link.
class SharedTripPlanScreen extends ConsumerWidget {
  const SharedTripPlanScreen({required this.slug, super.key});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final plan = ref.watch(sharedTripPlanProvider(slug));
    final localPlaces = {
      for (final place in ref.watch(allPlacesProvider).value ?? const <Place>[])
        place.id: place,
    };
    return Scaffold(
      appBar: AppBar(title: Text(content.text('routes.shared.screenTitle'))),
      body: plan.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(24),
          child: EmptyState(
            icon: error is SharedTripPlanNotFound
                ? Icons.link_off_rounded
                : Icons.cloud_off_rounded,
            title: content.text(
              error is SharedTripPlanNotFound
                  ? 'routes.shared.notFoundTitle'
                  : 'routes.loadError',
            ),
            message: error is SharedTripPlanNotFound
                ? content.text('routes.shared.notFoundMessage')
                : localizedError(error, content),
          ),
        ),
        data: (plan) {
          final stopCount =
              plan.days.fold<int>(0, (sum, day) => sum + day.stops.length);
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
            children: [
              Text(
                plan.ownerName.isEmpty
                    ? content.text('routes.shared.titleAnonymous')
                    : content.format(
                        'routes.shared.title',
                        {'name': plan.ownerName},
                      ),
                style: AppTypography.screenTitle,
              ),
              const SizedBox(height: 4),
              Text(
                content.format('routes.shared.summary', {
                  'days': plan.days.length,
                  'stops': stopCount,
                }),
                style: AppTypography.body.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              if (plan.days.isEmpty)
                EmptyState(
                  icon: Icons.map_outlined,
                  title: content.text('routes.shared.emptyTitle'),
                  message: content.text('routes.shared.emptyMessage'),
                ),
              for (final (index, day) in plan.days.indexed) ...[
                _SharedDayCard(
                  day: day,
                  position: index,
                  content: content,
                  localPlaces: localPlaces,
                ),
                const SizedBox(height: 14),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SharedDayCard extends StatelessWidget {
  const _SharedDayCard({
    required this.day,
    required this.position,
    required this.content,
    required this.localPlaces,
  });

  final SharedTripPlanDay day;
  final int position;
  final AppContent content;
  final Map<String, Place> localPlaces;

  @override
  Widget build(BuildContext context) {
    final date = day.plannedDate;
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              day.displayName(content, position),
              style: AppTypography.cardTitle,
            ),
            if (date != null) ...[
              const SizedBox(height: 2),
              Text(
                MaterialLocalizations.of(context).formatMediumDate(date),
                style: AppTypography.supporting.copyWith(color: secondary),
              ),
            ],
            const SizedBox(height: 8),
            for (final (index, stop) in day.stops.indexed)
              _SharedStopTile(
                number: index + 1,
                stop: stop,
                place: localPlaces[stop.id],
              ),
          ],
        ),
      ),
    );
  }
}

class _SharedStopTile extends StatelessWidget {
  const _SharedStopTile({
    required this.number,
    required this.stop,
    required this.place,
  });

  final int number;
  final SharedTripPlanStop stop;
  final Place? place;

  @override
  Widget build(BuildContext context) {
    final local = place;
    final thumbnail = local?.thumbnailUrl ?? stop.thumbnailUrl;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: local == null ? null : () => showPlaceDetailsSheet(context, local),
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: AppColors.cyan,
            foregroundColor: AppColors.background,
            child: Text('$number', style: AppTypography.labelStrong),
          ),
          const SizedBox(width: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox.square(
              dimension: 46,
              child: thumbnail == null
                  ? _EmojiThumb(emoji: stop.category.emoji)
                  : CachedNetworkImage(
                      imageUrl: thumbnail,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) =>
                          _EmojiThumb(emoji: stop.category.emoji),
                    ),
            ),
          ),
        ],
      ),
      title: Text(local?.name ?? stop.name, style: AppTypography.bodyStrong),
      subtitle: Text(local?.city ?? stop.city),
      trailing: local == null ? null : const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _EmojiThumb extends StatelessWidget {
  const _EmojiThumb({required this.emoji});

  final String emoji;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Center(child: Text(emoji, style: AppTypography.emojiMedium)),
      );
}
