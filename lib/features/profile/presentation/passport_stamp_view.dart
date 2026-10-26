import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/profile/application/passport_stamps.dart';

/// Size every stamp is laid out at before being scaled to [PassportStampView.size].
const _designSize = 92.0;

/// An inked passport stamp: plate number or country code, name and date,
/// tilted and shaped per stamp. Unearned stamps are a faint dashed outline.
class PassportStampView extends StatelessWidget {
  const PassportStampView({
    required this.stamp,
    required this.earned,
    this.size = _designSize,
    super.key,
  });

  final PassportStamp stamp;
  final bool earned;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ink = earned ? Color(stamp.colorValue) : const Color(0xFFB9AE96);
    final date = stamp.firstVisit;
    final border = switch (stamp.shape) {
      0 => const CircleBorder(),
      1 => RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      _ => const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(_designSize / 2),
            bottom: Radius.circular(10),
          ),
        ),
    };
    final face = Container(
      width: _designSize,
      height: _designSize,
      padding: const EdgeInsets.all(6),
      decoration: ShapeDecoration(
        shape: border.copyWith(
          side: BorderSide(color: ink, width: earned ? 2.4 : 1.4),
        ),
      ),
      child: Container(
        decoration: earned
            ? ShapeDecoration(
                shape: border.copyWith(
                  side: BorderSide(color: ink.withValues(alpha: .55)),
                ),
              )
            : null,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                stamp.kind == StampKind.country
                    ? '✈ ${stamp.badge}'
                    : stamp.badge,
                style: AppTypography.stampCode.copyWith(color: ink),
              ),
              const SizedBox(height: 2),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _designSize * .78),
                child: Text(
                  stamp.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: AppTypography.stampName.copyWith(color: ink),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                earned && date != null
                    ? '${_two(date.day)}.${_two(date.month)}.'
                        '${_two(date.year % 100)}'
                    : '—',
                style: AppTypography.stampDate.copyWith(color: ink),
              ),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      label: earned && date != null
          ? '${stamp.label}, ${date.day}.${date.month}.${date.year}'
          : stamp.label,
      child: SizedBox.square(
        dimension: size,
        // Text stays the same size relative to the stamp at any scale.
        child: FittedBox(
          child: Transform.rotate(
            angle: earned ? stamp.tiltDegrees * math.pi / 180 : 0,
            child: Opacity(opacity: earned ? .92 : .55, child: face),
          ),
        ),
      ),
    );
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}
