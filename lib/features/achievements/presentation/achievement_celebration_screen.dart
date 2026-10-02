import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/achievements/domain/achievement.dart';
import 'package:wanderlust_mobile/features/achievements/presentation/achievement_ui.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';

class AchievementCelebrationScreen extends StatefulWidget {
  const AchievementCelebrationScreen({
    required this.achievement,
    required this.content,
    required this.displayName,
    super.key,
  });

  final Achievement achievement;
  final AppContent content;
  final String displayName;

  @override
  State<AchievementCelebrationScreen> createState() =>
      _AchievementCelebrationScreenState();
}

class _AchievementCelebrationScreenState
    extends State<AchievementCelebrationScreen> {
  final _shareCardKey = GlobalKey();
  var _sharing = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                    color: Colors.white,
                  ),
                ),
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 9 / 16,
                      child: RepaintBoundary(
                        key: _shareCardKey,
                        child: _StoryCard(
                          achievement: widget.achievement,
                          content: widget.content,
                          displayName: widget.displayName,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _sharing ? null : _share,
                    icon: _sharing
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.ios_share_rounded),
                    label: Text(widget.content.text('achievement.share')),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final boundary = _shareCardKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(
        pixelRatio: 1080 / boundary.size.width,
      );
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final directory = await getTemporaryDirectory();
      final file = File(
        path.join(
          directory.path,
          'wanderlust-${widget.achievement.id.name}.png',
        ),
      );
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          sharePositionOrigin:
              boundary.localToGlobal(Offset.zero) & boundary.size,
          text: widget.content.format(
            'achievement.shareText',
            {'achievement': widget.content.text(widget.achievement.titleKey)},
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({
    required this.achievement,
    required this.content,
    required this.displayName,
  });

  final Achievement achievement;
  final AppContent content;
  final String displayName;

  @override
  Widget build(BuildContext context) {
    final color = achievement.id.color;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.background, AppColors.surface, color],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withValues(alpha: .7), width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 30),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.explore_rounded,
                  color: AppColors.cyan,
                  size: 28,
                ),
                const SizedBox(width: 8),
                Text(
                  'Wanderlust',
                  style: AppTypography.sectionTitle.copyWith(
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text('✦', style: AppTypography.emojiLarge.copyWith(color: color)),
            const SizedBox(height: 18),
            Container(
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .18),
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: .35),
                    blurRadius: 30,
                  ),
                ],
              ),
              child: Icon(achievement.id.icon, color: color, size: 58),
            ),
            const SizedBox(height: 24),
            Text(
              content.text('achievement.unlocked'),
              textAlign: TextAlign.center,
              style: AppTypography.labelStrong.copyWith(
                color: color,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              content.text(achievement.titleKey),
              textAlign: TextAlign.center,
              style: AppTypography.display.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(
              content.text(achievement.detailKey),
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: Colors.white70),
            ),
            const Spacer(),
            Text(
              displayName,
              style: AppTypography.cardTitle.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 6),
            Text(
              content.text('achievement.storyFooter'),
              textAlign: TextAlign.center,
              style: AppTypography.supporting.copyWith(color: Colors.white60),
            ),
          ],
        ),
      ),
    );
  }
}
