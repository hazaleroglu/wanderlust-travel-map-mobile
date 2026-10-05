import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/achievements/domain/achievement.dart';
import 'package:wanderlust_mobile/features/achievements/presentation/achievement_ui.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';

class AchievementCelebrationScreen extends ConsumerStatefulWidget {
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
  ConsumerState<AchievementCelebrationScreen> createState() =>
      _AchievementCelebrationScreenState();
}

class _AchievementCelebrationScreenState
    extends ConsumerState<AchievementCelebrationScreen> {
  final _shareCardKey = GlobalKey();
  var _sharing = false;
  var _backgroundIndex = 0;

  String get _preferenceKey =>
      'achievement_background_${widget.achievement.id.name}';

  List<String> get _backgrounds => widget.achievement.id.storyBackgroundAssets;

  @override
  void initState() {
    super.initState();
    _restoreBackground();
  }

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
                          backgroundAsset: _backgrounds[_backgroundIndex],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _BackgroundPicker(
                  assets: _backgrounds,
                  selectedIndex: _backgroundIndex,
                  onSelected: _selectBackground,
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

  Future<void> _restoreBackground() async {
    final stored = await ref.read(secureStorageProvider).read(
          key: _preferenceKey,
        );
    final index = int.tryParse(stored ?? '') ?? 0;
    if (!mounted) return;
    setState(() => _backgroundIndex = index.clamp(0, _backgrounds.length - 1));
  }

  Future<void> _selectBackground(int index) async {
    if (index == _backgroundIndex) return;
    setState(() => _backgroundIndex = index);
    await ref.read(secureStorageProvider).write(
          key: _preferenceKey,
          value: '$index',
        );
  }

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
    required this.backgroundAsset,
  });

  final Achievement achievement;
  final AppContent content;
  final String displayName;
  final String avatarFallback;
  final String? avatarUrl;
  final String backgroundAsset;

  @override
  Widget build(BuildContext context) {
    final color = achievement.id.color;
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            backgroundAsset,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x52020C18),
                  Color(0x26061525),
                  Color(0xC9061525),
                ],
                stops: [0, .48, 1],
              ),
            ),
          ),
          CustomPaint(
            painter: _AuroraJourneyPainter(accent: color),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border:
                    Border.all(color: AppColors.cyan.withValues(alpha: .55)),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 27),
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
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.cyan.withValues(alpha: .5),
                            blurRadius: 16,
                          ),
                        ],
                      ),
                      child: UserAvatar(
                        fallback: avatarFallback,
                        imageUrl: avatarUrl,
                        radius: 25,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          AppTypography.cardTitle.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      content.text('achievement.storyFooter'),
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: AppTypography.supporting
                          .copyWith(color: Colors.white60),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension on AchievementId {
  List<String> get storyBackgroundAssets => switch (this) {
        AchievementId.historyExplorer => const [
            'assets/achievements/aurora-history.jpg',
            'assets/achievements/aurora-history-2.jpg',
            'assets/achievements/aurora-history-3.jpg',
          ],
        AchievementId.natureExplorer || AchievementId.adventurer => const [
            'assets/achievements/aurora-nature.jpg',
            'assets/achievements/aurora-nature-2.jpg',
            'assets/achievements/aurora-nature-3.jpg',
          ],
        AchievementId.seaExplorer => const [
            'assets/achievements/aurora-sea.jpg',
            'assets/achievements/aurora-sea-2.jpg',
            'assets/achievements/aurora-sea-3.jpg',
          ],
        AchievementId.cityHopper || AchievementId.fiveCountries => const [
            'assets/achievements/aurora-city.jpg',
            'assets/achievements/aurora-city-2.jpg',
            'assets/achievements/aurora-city-3.jpg',
          ],
        AchievementId.firstDiscovery ||
        AchievementId.fivePlaces ||
        AchievementId.tenPlaces ||
        AchievementId.firstRoute ||
        AchievementId.masterPlanner =>
          const [
            'assets/achievements/aurora-city.jpg',
            'assets/achievements/aurora-city-2.jpg',
            'assets/achievements/aurora-city-3.jpg',
          ],
      };
}

class _BackgroundPicker extends StatelessWidget {
  const _BackgroundPicker({
    required this.assets,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> assets;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 58,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(assets.length, (index) {
            final selected = selectedIndex == index;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Semantics(
                button: true,
                selected: selected,
                child: InkWell(
                  onTap: () => onSelected(index),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: selected ? 66 : 54,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? AppColors.cyan : Colors.white24,
                        width: selected ? 2 : 1,
                      ),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: AppColors.cyan.withValues(alpha: .35),
                                blurRadius: 12,
                              ),
                            ]
                          : null,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(assets[index], fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      );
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
  Widget build(BuildContext context) => SizedBox.square(
        dimension: 138,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.cyan.withValues(alpha: .58),
                blurRadius: 34,
              ),
              BoxShadow(
                color: AppColors.green.withValues(alpha: .42),
                blurRadius: 54,
              ),
            ],
          ),
          child: ClipPath(
            clipper: const _HexagonClipper(),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.cyan,
                    Colors.white,
                    color,
                    AppColors.green,
                  ],
                  stops: const [0, .25, .68, 1],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(7),
                child: ClipPath(
                  clipper: const _HexagonClipper(),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          color.withValues(alpha: .38),
                          AppColors.background,
                        ],
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          achievement.id.icon,
                          color: Colors.black.withValues(alpha: .55),
                          size: 61,
                        ),
                        Transform.translate(
                          offset: const Offset(0, -2),
                          child: Icon(
                            achievement.id.icon,
                            color: Colors.white,
                            size: 58,
                            shadows: [
                              Shadow(color: color, blurRadius: 14),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _HexagonClipper extends CustomClipper<Path> {
  const _HexagonClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width * .5, 0)
    ..lineTo(size.width, size.height * .25)
    ..lineTo(size.width, size.height * .75)
    ..lineTo(size.width * .5, size.height)
    ..lineTo(0, size.height * .75)
    ..lineTo(0, size.height * .25)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _AuroraJourneyPainter extends CustomPainter {
  const _AuroraJourneyPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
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

  @override
  bool shouldRepaint(covariant _AuroraJourneyPainter oldDelegate) =>
      oldDelegate.accent != accent;
}
