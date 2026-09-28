import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';

class WanderlustMark extends StatelessWidget {
  const WanderlustMark({
    super.key,
    this.size = 46,
    this.tone = WanderlustLogoTone.adaptive,
  });
  final double size;
  final WanderlustLogoTone tone;

  @override
  Widget build(BuildContext context) {
    final effectiveTone = tone == WanderlustLogoTone.adaptive
        ? (Theme.of(context).brightness == Brightness.dark
            ? WanderlustLogoTone.white
            : WanderlustLogoTone.cyan)
        : tone;
    final asset = switch (effectiveTone) {
      WanderlustLogoTone.white => 'assets/branding/wanderlust-logo-white.png',
      WanderlustLogoTone.emerald =>
        'assets/branding/wanderlust-logo-emerald.png',
      WanderlustLogoTone.cyan ||
      WanderlustLogoTone.adaptive =>
        'assets/branding/wanderlust-logo-cyan.png',
    };
    return SizedBox.square(
      dimension: size,
      child: Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        semanticLabel: 'Wanderlust logosu',
      ),
    );
  }
}

enum WanderlustLogoTone { adaptive, cyan, emerald, white }

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    required this.fallback,
    this.imageUrl,
    this.radius = 24,
    super.key,
  });

  final String fallback;
  final String? imageUrl;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipOval(
        child: SizedBox.square(
          dimension: radius * 2,
          child: ColoredBox(
            color: AppColors.cyan.withValues(alpha: .18),
            child: imageUrl == null
                ? Center(
                    child: Text(
                      fallback,
                      style: TextStyle(fontSize: radius * .9),
                    ),
                  )
                : CachedNetworkImage(
                    imageUrl: imageUrl!,
                    fit: BoxFit.cover,
                    memCacheWidth: (radius * 4).round(),
                    maxWidthDiskCache: (radius * 4).round(),
                    errorWidget: (_, __, ___) => Center(
                      child: Text(
                        fallback,
                        style: TextStyle(fontSize: radius * .9),
                      ),
                    ),
                  ),
          ),
        ),
      );
}

class WanderlustWordmark extends StatelessWidget {
  const WanderlustWordmark({super.key, this.height = 44});

  final double height;

  @override
  Widget build(BuildContext context) => Transform.translate(
        offset: const Offset(0, 4),
        child: Image.asset(
          'assets/branding/wanderlust-stacked-wordmark-white-v4.png',
          height: height,
          width: height * 3,
          fit: BoxFit.contain,
          alignment: Alignment.centerLeft,
          filterQuality: FilterQuality.high,
          semanticLabel: 'Wanderlust Travel Guide',
        ),
      );
}

class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 34,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.2,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 14),
            trailing!,
          ],
        ],
      );
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: color ?? scheme.surfaceContainerHighest.withValues(alpha: .84),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            border: Border.all(color: scheme.outlineVariant),
            borderRadius: BorderRadius.circular(20),
          ),
          child: child,
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.cyan.withValues(alpha: .1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.cyan, size: 34),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      );
}
