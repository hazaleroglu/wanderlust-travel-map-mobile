import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';
import 'package:wanderlust_mobile/features/profile/application/passport_stamps.dart';
import 'package:wanderlust_mobile/features/profile/presentation/passport_stamp_view.dart';
import 'package:wanderlust_mobile/features/profile/presentation/passport_story_screen.dart';
import 'package:wanderlust_mobile/features/profile/presentation/visited_dates_provider.dart';

/// Passport paper: the same warm cream in light and dark themes.
const passportPaper = Color(0xFFEFE6D2);
const paperInk = Color(0xFF5B4A2E);

/// Every earned country stamp, with a story-sized share.
class PassportStampsScreen extends ConsumerWidget {
  const PassportStampsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final places = ref.watch(allPlacesProvider).value ?? const [];
    final dates = ref.watch(visitedDatesProvider).value ?? const {};
    final stamps = earnedStamps(
      places,
      locale: content.locale,
      visitedDates: dates,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(content.text('stamps.title')),
        actions: [
          if (stamps.isNotEmpty)
            IconButton(
              tooltip: content.text('stamps.shareStory'),
              icon: const Icon(Icons.ios_share_rounded),
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  fullscreenDialog: true,
                  builder: (_) => PassportStoryScreen(stamps: stamps),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 32),
        children: [
          Text(
            content.format('stamps.countrySummary', {'count': stamps.length}),
            style: AppTypography.body.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          _PaperPage(
            title: content.text('stamps.countries'),
            child: stamps.isEmpty
                ? Text(
                    content.text('stamps.empty'),
                    style: AppTypography.supporting.copyWith(color: paperInk),
                  )
                : _StampWrap(stamps: stamps, content: content),
          ),
        ],
      ),
    );
  }
}

class _PaperPage extends StatelessWidget {
  const _PaperPage({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: BoxDecoration(
          color: passportPaper,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTypography.cardTitle.copyWith(color: paperInk),
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );
}

class _StampWrap extends StatelessWidget {
  const _StampWrap({required this.stamps, required this.content});

  final List<PassportStamp> stamps;
  final AppContent content;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 10,
        runSpacing: 12,
        children: [
          for (final stamp in stamps)
            GestureDetector(
              onTap: () => showAppNotice(
                context,
                content.format('stamps.firstPlace', {
                  'name': stamp.label,
                  'place': stamp.firstPlace ?? '',
                }),
                duration: const Duration(seconds: 2),
              ),
              child: PassportStampView(stamp: stamp, earned: true, size: 74),
            ),
        ],
      );
}

/// The moment a new stamp lands: it "thuds" onto a passport page and can be
/// shared as an image.
Future<void> showStampCelebration(
  BuildContext context, {
  required PassportStamp stamp,
  required int stampNumber,
  required AppContent content,
}) =>
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => _StampCelebration(
        stamp: stamp,
        stampNumber: stampNumber,
        content: content,
      ),
    );

class _StampCelebration extends StatefulWidget {
  const _StampCelebration({
    required this.stamp,
    required this.stampNumber,
    required this.content,
  });

  final PassportStamp stamp;
  final int stampNumber;
  final AppContent content;

  @override
  State<_StampCelebration> createState() => _StampCelebrationState();
}

class _StampCelebrationState extends State<_StampCelebration> {
  final _cardKey = GlobalKey();
  var _sharing = false;

  @override
  Widget build(BuildContext context) {
    final content = widget.content;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RepaintBoundary(
            key: _cardKey,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
              decoration: BoxDecoration(
                color: passportPaper,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    content.text('stamps.passportName'),
                    style: AppTypography.label.copyWith(
                      color: paperInk,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // The "thud": the stamp drops in large and settles.
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 1.8, end: 1),
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutBack,
                    builder: (context, scale, child) => Opacity(
                      opacity: ((1.8 - scale) / .8).clamp(0.0, 1.0),
                      child: Transform.scale(scale: scale, child: child),
                    ),
                    child: PassportStampView(
                      stamp: widget.stamp,
                      earned: true,
                      size: 150,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    content.text('stamps.newTitle'),
                    style: AppTypography.sectionTitle.copyWith(
                      color: Color(widget.stamp.colorValue),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    content.format('stamps.added', {
                      'name': widget.stamp.label,
                    }),
                    textAlign: TextAlign.center,
                    style: AppTypography.body.copyWith(color: paperInk),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    content.format('stamps.count', {
                      'count': widget.stampNumber,
                    }),
                    style: AppTypography.supporting.copyWith(color: paperInk),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: Text(content.text('stamps.close')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _sharing ? null : _share,
                  icon: const Icon(Icons.ios_share_rounded),
                  label: Text(content.text('stamps.share')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(
        pixelRatio: 1080 / boundary.size.width,
      );
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final directory = await getTemporaryDirectory();
      final file = File(
        path.join(directory.path, 'wanderlust-stamp-${widget.stamp.key}.png'),
      );
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          sharePositionOrigin:
              boundary.localToGlobal(Offset.zero) & boundary.size,
          text: widget.content.format(
            'stamps.shareText',
            {'name': widget.stamp.label},
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }
}
