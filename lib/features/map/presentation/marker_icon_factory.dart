import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

Future<Uint8List> createWanderlustMarker({
  required Color accent,
  required IconData icon,
  required bool favorite,
  required bool visited,
  bool selected = false,
}) async {
  const width = 112.0;
  const height = 128.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final center = const Offset(width / 2, 55);
  final shadow = Paint()
    ..color = Colors.black.withValues(alpha: .35)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
  final glow = Paint()
    ..color = accent.withValues(alpha: .45)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);

  if (selected) canvas.drawCircle(center, 47, glow);
  canvas.drawCircle(center.translate(0, 5), 40, shadow);
  canvas.drawPath(
    Path()
      ..moveTo(46, 86)
      ..lineTo(56, 119)
      ..lineTo(66, 86)
      ..close(),
    Paint()..color = accent,
  );
  canvas.drawCircle(center, selected ? 43 : 40, Paint()..color = accent);
  canvas.drawCircle(
    center,
    selected ? 36 : 33,
    Paint()..color = const Color(0xFF111827),
  );

  final iconPainter = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: selected ? 43 : 39,
        color: Colors.white,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  iconPainter.paint(
    canvas,
    center - Offset(iconPainter.width / 2, iconPainter.height / 2),
  );

  if (favorite || visited) {
    final badgeCenter = const Offset(88, 23);
    final badgeColor =
        visited ? const Color(0xFF34D399) : const Color(0xFFFF6B6B);
    canvas.drawCircle(badgeCenter, 15, Paint()..color = Colors.white);
    canvas.drawCircle(badgeCenter, 12.5, Paint()..color = badgeColor);
    final badgeIcon = visited ? Icons.check_rounded : Icons.favorite_rounded;
    final badgePainter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(badgeIcon.codePoint),
        style: TextStyle(
          fontFamily: badgeIcon.fontFamily,
          fontSize: 16,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    badgePainter.paint(
      canvas,
      badgeCenter - Offset(badgePainter.width / 2, badgePainter.height / 2),
    );
  }

  final image =
      await recorder.endRecording().toImage(width.toInt(), height.toInt());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

/// A cluster marker image and how to place it: [anchor] is the bubble's
/// centre as a fraction of the image, so the bubble sits on the cluster.
typedef ClusterMarkerImage = ({
  Uint8List bytes,
  double width,
  double height,
  Offset anchor,
});

const _clusterNavy = Color(0xFF102B45);
const _clusterInk = Color(0xFFF1F5F9);
// Google's map tiles are light, so labels are dark text on a white halo.
const _clusterLabel = Color(0xFF102B45);
const _clusterLabelMuted = Color(0xFF475569);
const _clusterScale = 3.0;

/// The iOS cluster look: a navy bubble with a thin ring in the main
/// category's colour and the count, and underneath, on a halo rather than a
/// background, the cluster's name and "+N tane daha". Sizes are logical points.
Future<ClusterMarkerImage> createClusterMarker({
  required int count,
  required Color ring,
  required String title,
  required String subtitle,
}) async {
  // log2 keeps big clusters from swallowing the map: 2 → 34pt, 10 → 45pt,
  // 100 → 60pt, capped at 64pt (same as iOS).
  final diameter =
      math.min(64.0, 28 + 6.5 * math.log(math.max(count, 2)) / math.ln2);
  const maxTextWidth = 150.0;
  const lineHeight = 14.0;
  const shadowRoom = 4.0;

  // Each line is drawn twice: a white outline (the halo), then the text.
  (TextPainter, TextPainter) label(
    String text,
    Color color,
    FontWeight weight,
  ) {
    TextPainter painter(TextStyle style) => TextPainter(
          text: TextSpan(text: text, style: style),
          maxLines: 1,
          ellipsis: '…',
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: maxTextWidth);
    final style = TextStyle(fontSize: 11, fontWeight: weight);
    return (
      painter(
        style.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeJoin = StrokeJoin.round
            ..color = Colors.white.withValues(alpha: .92),
        ),
      ),
      painter(style.copyWith(color: color)),
    );
  }

  final titlePainters = label(title, _clusterLabel, FontWeight.w600);
  final subtitlePainters = label(subtitle, _clusterLabelMuted, FontWeight.w500);
  final textWidth = math.max(titlePainters.$1.width, subtitlePainters.$1.width);
  final width = math.max(diameter, textWidth + 4) + shadowRoom * 2;
  final textTop = shadowRoom + diameter + 2;
  final height = textTop + lineHeight * 2 + shadowRoom;
  final bubbleCenter = Offset(width / 2, shadowRoom + diameter / 2);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(_clusterScale);
  final shadow = Paint()
    ..color = Colors.black.withValues(alpha: .3)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

  canvas
    ..drawCircle(bubbleCenter.translate(0, 2), diameter / 2 - 2, shadow)
    ..drawCircle(bubbleCenter, diameter / 2 - 2, Paint()..color = ring)
    ..drawCircle(
      bubbleCenter,
      diameter / 2 - 2 - math.max(3, diameter * .07),
      Paint()..color = _clusterNavy,
    );
  final countPainter = TextPainter(
    text: TextSpan(
      text: '$count',
      style: TextStyle(
        fontSize: math.max(12, diameter * .32),
        fontWeight: FontWeight.w700,
        color: _clusterInk,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  countPainter.paint(
    canvas,
    bubbleCenter - Offset(countPainter.width / 2, countPainter.height / 2),
  );

  for (final (painters, top) in [
    (titlePainters, textTop),
    (subtitlePainters, textTop + lineHeight),
  ]) {
    final left = (width - painters.$1.width) / 2;
    painters.$1.paint(canvas, Offset(left, top));
    painters.$2.paint(canvas, Offset(left, top));
  }

  final image = await recorder.endRecording().toImage(
        (width * _clusterScale).ceil(),
        (height * _clusterScale).ceil(),
      );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return (
    bytes: bytes!.buffer.asUint8List(),
    width: width,
    height: height,
    anchor: Offset(.5, bubbleCenter.dy / height),
  );
}
