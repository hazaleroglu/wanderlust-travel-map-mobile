import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';

enum AppNoticeTone { info, success, warning, error }

/// Shows a themed notice that slides in from the top of the screen.
///
/// Notices live in the root overlay so they stay visible above bottom sheets
/// and the keyboard; a new notice replaces the one on screen. Tap or swipe up
/// to dismiss.
void showAppNotice(
  BuildContext context,
  String message, {
  AppNoticeTone tone = AppNoticeTone.info,
  String? title,
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _activeNotice?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _AppNoticeView(
      message: message,
      title: title,
      tone: tone,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration ??
          Duration(
            seconds: actionLabel != null || tone == AppNoticeTone.error ? 5 : 4,
          ),
      onDismissed: () {
        if (_activeNotice == entry) _activeNotice = null;
        if (entry.mounted) entry.remove();
      },
    ),
  );
  _activeNotice = entry;
  overlay.insert(entry);
}

/// Removes the notice on screen, if any.
void hideAppNotice() {
  _activeNotice?.remove();
  _activeNotice = null;
}

OverlayEntry? _activeNotice;

class _AppNoticeView extends StatefulWidget {
  const _AppNoticeView({
    required this.message,
    required this.tone,
    required this.duration,
    required this.onDismissed,
    this.title,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? title;
  final AppNoticeTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final VoidCallback onDismissed;

  @override
  State<_AppNoticeView> createState() => _AppNoticeViewState();
}

class _AppNoticeViewState extends State<_AppNoticeView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    reverseDuration: const Duration(milliseconds: 200),
  )..forward();
  Timer? _timer;
  var _dismissing = false;
  var _dragOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, _dismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animation.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    if (_dismissing) return;
    _dismissing = true;
    _timer?.cancel();
    await _animation.reverse();
    widget.onDismissed();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accent = switch (widget.tone) {
      AppNoticeTone.info => dark ? AppColors.cyan : theme.colorScheme.primary,
      AppNoticeTone.success => AppColors.green,
      AppNoticeTone.warning => AppColors.gold,
      AppNoticeTone.error => AppColors.coral,
    };
    final icon = switch (widget.tone) {
      AppNoticeTone.info => Icons.info_outline_rounded,
      AppNoticeTone.success => Icons.check_rounded,
      AppNoticeTone.warning => Icons.warning_amber_rounded,
      AppNoticeTone.error => Icons.error_outline_rounded,
    };
    final textColor = theme.colorScheme.onSurface;
    final curve = CurvedAnimation(
      parent: _animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final title = widget.title;
    final actionLabel = widget.actionLabel;

    return Positioned(
      left: 12,
      right: 12,
      top: MediaQuery.paddingOf(context).top + 8,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SlideTransition(
            position: Tween(begin: const Offset(0, -1.2), end: Offset.zero)
                .animate(curve),
            child: FadeTransition(
              opacity: curve,
              child: Semantics(
                container: true,
                liveRegion: true,
                child: GestureDetector(
                  onTap: _dismiss,
                  onVerticalDragStart: (_) => _dragOffset = 0,
                  onVerticalDragUpdate: (details) =>
                      _dragOffset += details.delta.dy,
                  onVerticalDragEnd: (details) {
                    final velocity = details.primaryVelocity ?? 0;
                    if (velocity < -100 || _dragOffset < -16) _dismiss();
                  },
                  child: Material(
                    type: MaterialType.transparency,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                      decoration: BoxDecoration(
                        color: dark ? AppColors.card : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: accent.withValues(alpha: dark ? .45 : .35),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: dark ? .35 : .12,
                            ),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: .16),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(icon, size: 20, color: accent),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (title != null) ...[
                                  Text(
                                    title,
                                    style: AppTypography.cardTitle.copyWith(
                                      color: textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                ],
                                Text(
                                  widget.message,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: (title == null
                                          ? AppTypography.bodyStrong
                                          : AppTypography.body)
                                      .copyWith(
                                    color: title == null
                                        ? textColor
                                        : theme.textTheme.bodySmall?.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (actionLabel != null)
                            TextButton(
                              onPressed: () {
                                widget.onAction?.call();
                                _dismiss();
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: accent,
                                textStyle: AppTypography.button,
                              ),
                              child: Text(actionLabel),
                            )
                          else
                            const SizedBox(width: 4),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
