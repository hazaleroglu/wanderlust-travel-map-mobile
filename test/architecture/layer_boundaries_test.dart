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
}
