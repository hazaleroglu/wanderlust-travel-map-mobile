import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/map/presentation/marker_icon_factory.dart';

void main() {
  testWidgets('cluster marker has the bubble on top and the label pill below',
      (tester) async {
    await tester.runAsync(() async {
      final small = await createClusterMarker(
        count: 2,
        ring: Colors.redAccent,
        title: 'Fethiye',
        subtitle: '+1 tane daha',
      );
      final big = await createClusterMarker(
        count: 240,
        ring: Colors.purpleAccent,
        title: 'Gümüşlük (Myndos) ve çok uzun bir yer adı daha',
        subtitle: '+239 tane daha',
      );

      // Bigger clusters get a bigger bubble; long names are cut short.
      expect(big.height, greaterThan(small.height));
      // 134pt text + pill padding + shadow room: long names are cut there.
      expect(big.width, lessThanOrEqualTo(134 + 16 + 8));
      expect(small.width, lessThan(big.width));
      for (final image in [small, big]) {
        expect(image.anchor.dx, .5);
        expect(image.anchor.dy, inExclusiveRange(0, .6));
        final decoded = await ui.instantiateImageCodec(image.bytes);
        final frame = await decoded.getNextFrame();
        expect(frame.image.width, (image.width * 3).ceil());
        expect(frame.image.height, (image.height * 3).ceil());
      }
    });
  });
}
