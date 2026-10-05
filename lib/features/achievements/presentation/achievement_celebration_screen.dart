import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/features/achievements/domain/achievement.dart';
import 'package:wanderlust_mobile/features/achievements/presentation/achievement_ui.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';

class AchievementCelebrationScreen extends StatefulWidget {
  const AchievementCelebrationScreen({
    required this.achievement,
    required this.content,
    required this.displayName,
    required this.avatarFallback,
    this.avatarUrl,
    super.key,
  });

  final Achievement achievement;
  final AppContent content;
  final String displayName;
  final String avatarFallback;
  final String? avatarUrl;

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
                          avatarFallback: widget.avatarFallback,
                          avatarUrl: widget.avatarUrl,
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
    required this.avatarFallback,
    required this.avatarUrl,
  });

  final Achievement achievement;
  final AppContent content;
  final String displayName;
  final String avatarFallback;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final color = achievement.id.color;
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: CustomPaint(
        painter: _AuroraJourneyPainter(accent: color),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.cyan.withValues(alpha: .55)),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 27),
            child: Column(
              children: [
                const _StoryBrand(),
                const Spacer(flex: 2),
                Text(
                  content.text('achievement.unlocked').toUpperCase(),
                  textAlign: TextAlign.center,
                  style: AppTypography.labelStrong.copyWith(
                    color: Colors.white,
                    letterSpacing: 2.5,
                  ),
                ),
                const SizedBox(height: 18),
                _AuroraBadge(achievement: achievement, color: color),
                const SizedBox(height: 22),
                Text(
                  content.text(achievement.titleKey),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.display.copyWith(
                    color: Colors.white,
                    shadows: const [
                      Shadow(color: Colors.black54, blurRadius: 12),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  content.text(achievement.detailKey),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(color: Colors.white70),
                ),
                const Spacer(flex: 2),
                UserAvatar(
                  fallback: avatarFallback,
                  imageUrl: avatarUrl,
                  radius: 27,
                ),
                const SizedBox(height: 9),
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 5),
                Text(
                  content.text('achievement.storyFooter'),
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style:
                      AppTypography.supporting.copyWith(color: Colors.white60),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StoryBrand extends StatelessWidget {
  const _StoryBrand();

  @override
  Widget build(BuildContext context) => const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          WanderlustMark(size: 42, tone: WanderlustLogoTone.white),
          SizedBox(width: 10),
          WanderlustWordmark(height: 39),
        ],
      );
}

class _AuroraBadge extends StatelessWidget {
  const _AuroraBadge({required this.achievement, required this.color});

  final Achievement achievement;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 124,
        height: 124,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.cyan.withValues(alpha: .95),
              color,
              AppColors.green,
            ],
          ),
          shape: BoxShape.circle,
          border:
              Border.all(color: Colors.white.withValues(alpha: .9), width: 3),
          boxShadow: [
            BoxShadow(
              color: AppColors.cyan.withValues(alpha: .55),
              blurRadius: 34,
            ),
            BoxShadow(
              color: AppColors.green.withValues(alpha: .4),
              blurRadius: 54,
            ),
          ],
        ),
        padding: const EdgeInsets.all(7),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.background.withValues(alpha: .92),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: .35)),
          ),
          child: Icon(achievement.id.icon, color: Colors.white, size: 58),
        ),
      );
}

class _AuroraJourneyPainter extends CustomPainter {
  const _AuroraJourneyPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF020C18), AppColors.background, Color(0xFF071F2C)],
        ).createShader(bounds),
    );

    _paintGlow(canvas, size, const Offset(.05, .22), AppColors.cyan, .58);
    _paintGlow(canvas, size, const Offset(.94, .48), AppColors.green, .52);
    _paintGlow(canvas, size, const Offset(.28, .75), accent, .28);

    final contour = Paint()
      ..color = AppColors.cyan.withValues(alpha: .11)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 6; i++) {
      final inset = 20.0 + (i * 14);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width * .88, size.height * .16),
          width: size.width * .72 - inset,
          height: size.height * .27 - inset,
        ),
        contour,
      );
    }

    final route = Path()
      ..moveTo(-8, size.height * .37)
      ..cubicTo(
        size.width * .23,
        size.height * .29,
        size.width * .58,
        size.height * .53,
        size.width + 10,
        size.height * .32,
      );
    canvas.drawPath(
      route,
      Paint()
        ..color = Colors.white.withValues(alpha: .28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );

    final starPaint = Paint()..color = Colors.white.withValues(alpha: .72);
    const stars = [
      Offset(.12, .12),
      Offset(.84, .10),
      Offset(.90, .27),
      Offset(.14, .55),
      Offset(.82, .67),
      Offset(.21, .83),
      Offset(.73, .88),
    ];
    for (var i = 0; i < stars.length; i++) {
      final point = Offset(stars[i].dx * size.width, stars[i].dy * size.height);
      canvas.drawCircle(point, i.isEven ? 1.7 : 1.1, starPaint);
      if (i.isEven) {
        canvas.drawLine(
          point - const Offset(5, 0),
          point + const Offset(5, 0),
          starPaint,
        );
        canvas.drawLine(
          point - const Offset(0, 5),
          point + const Offset(0, 5),
          starPaint,
        );
      }
    }
  }

  void _paintGlow(
    Canvas canvas,
    Size size,
    Offset anchor,
    Color color,
    double opacity,
  ) {
    final center = Offset(anchor.dx * size.width, anchor.dy * size.height);
    final radius = size.width * .72;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: opacity), Colors.transparent],
        ).createShader(Rect.fromCircle(center: center, radius: radius))
        ..blendMode = BlendMode.screen,
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraJourneyPainter oldDelegate) =>
      oldDelegate.accent != accent;
}
