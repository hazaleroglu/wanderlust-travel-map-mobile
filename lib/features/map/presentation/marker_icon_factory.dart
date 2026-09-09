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
