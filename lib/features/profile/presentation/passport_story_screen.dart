import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/profile/application/passport_stamps.dart';
import 'package:wanderlust_mobile/features/profile/presentation/passport_stamp_view.dart';
import 'package:wanderlust_mobile/features/profile/presentation/passport_stamps_screen.dart';

/// Story canvas in logical points; captured at 3x for a 1080×1920 image.
const storySize = Size(360, 640);
const _storyPixelRatio = 3.0;
const _maxStoryStamps = 9;

/// Preview of the passport as an Instagram-story image, with a share button.
class PassportStoryScreen extends ConsumerStatefulWidget {
  const PassportStoryScreen({required this.stamps, super.key});

  final List<PassportStamp> stamps;

  @override
  ConsumerState<PassportStoryScreen> createState() =>
      _PassportStoryScreenState();
}

class _PassportStoryScreenState extends ConsumerState<PassportStoryScreen> {
  final _storyKey = GlobalKey();
  var _sharing = false;

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final name = ref.watch(authControllerProvider).value?.displayName ?? '';
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(content.text('stamps.shareStory')),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: storySize.width / storySize.height,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: FittedBox(
                        child: RepaintBoundary(
                          key: _storyKey,
                          child: PassportStoryCard(
                            stamps: widget.stamps,
                            name: name,
                            content: content,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _sharing ? null : () => _share(content),
                  icon: const Icon(Icons.ios_share_rounded),
                  label: Text(content.text('stamps.shareStory')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _share(AppContent content) async {
    setState(() => _sharing = true);
    try {
      final boundary = _storyKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      // Ignores the preview's scaling: the image is the card's own size.
      final image = await boundary.toImage(pixelRatio: _storyPixelRatio);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final directory = await getTemporaryDirectory();
      final file = File(path.join(directory.path, 'wanderlust-passport.png'));
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: content.format(
            'stamps.storyShareText',
            {'count': widget.stamps.length},
          ),
          sharePositionOrigin:
              box == null ? null : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }
}

/// The 9:16 story itself: name, country count and the latest stamps on a
/// passport page. Text stays clear of the story's top and bottom bars.
class PassportStoryCard extends StatelessWidget {
  const PassportStoryCard({
    required this.stamps,
    required this.name,
    required this.content,
    super.key,
  });

  final List<PassportStamp> stamps;
  final String name;
  final AppContent content;

  @override
  Widget build(BuildContext context) {
    final shown = stamps.take(_maxStoryStamps).toList(growable: false);
    final more = stamps.length - shown.length;
    return Container(
      width: storySize.width,
      height: storySize.height,
      padding: const EdgeInsets.fromLTRB(24, 84, 24, 84),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.background, AppColors.surface, AppColors.card],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            content.text('stamps.passportName'),
            style: AppTypography.labelStrong.copyWith(
              color: AppColors.gold,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 14),
          if (name.isNotEmpty)
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.screenTitle.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            content.format('stamps.storyCount', {'count': stamps.length}),
            style: AppTypography.hero.copyWith(color: AppColors.cyan),
          ),
          Text(
            content.text('stamps.storyTagline'),
            style: AppTypography.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: passportPaper,
                borderRadius: BorderRadius.circular(22),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    SizedBox(
                      width: 3 * 84 + 2 * 12,
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 12,
                        runSpacing: 14,
                        children: [
                          for (final stamp in shown)
                            PassportStampView(
                              stamp: stamp,
                              earned: true,
                              size: 84,
                            ),
                        ],
                      ),
                    ),
                    if (more > 0) ...[
                      const SizedBox(height: 12),
                      Text(
                        content.format('stamps.storyMore', {'count': more}),
                        style: AppTypography.labelStrong.copyWith(
                          color: paperInk,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              'wanderlusttravelguide.com',
              style: AppTypography.label.copyWith(
                color: AppColors.textSecondary,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
