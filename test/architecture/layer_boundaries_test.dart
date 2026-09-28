import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('inner layers do not depend on UI or data layers', () {
    final violations = <String>[];
    final features = Directory('lib/features');

    for (final entity in features.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final isInnerLayer = entity.path.contains('/domain/') ||
          entity.path.contains('/application/');
      if (!isInnerLayer) continue;

      final source = entity.readAsStringSync();
      if (source.contains('package:flutter/material.dart') ||
          source.contains('package:flutter/widgets.dart') ||
          source.contains('/presentation/') ||
          source.contains('/data/')) {
        violations.add(entity.path);
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Domain/application katmanları dış katmanlara bağımlı olmamalı.',
    );
  });

  test('screens use the shared typography scale', () {
    final violations = <String>[];
    final features = Directory('lib/features');

    for (final entity in features.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (!entity.path.contains('/presentation/')) continue;
      // Marker labels are drawn into bitmap canvases and intentionally use
      // pixel dimensions rather than the responsive UI type scale.
      if (entity.path.endsWith('marker_icon_factory.dart')) continue;

      final lines = entity.readAsLinesSync();
      for (var index = 0; index < lines.length; index++) {
        if (lines[index].contains('fontSize:') ||
            lines[index].contains('fontWeight:')) {
          violations.add('${entity.path}:${index + 1}');
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Ekran tipografisi AppTypography rolleri üzerinden gelmeli.',
    );
  });
}
