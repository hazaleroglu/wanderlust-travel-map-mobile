import 'dart:io';

import 'package:flutter/foundation.dart';

/// Whether Apple Maps can open multi-stop `maps.apple.com/directions` links.
/// The unified URL format arrived in iOS 18.4; older versions only understand
/// the legacy `saddr`/`daddr` parameters.
bool appleMapsSupportsDirectionsUrl() {
  if (!Platform.isIOS) return false;
  return iosSupportsDirectionsUrl(Platform.operatingSystemVersion);
}

@visibleForTesting
bool iosSupportsDirectionsUrl(String operatingSystemVersion) {
  final match = RegExp(r'(\d+)\.(\d+)').firstMatch(operatingSystemVersion);
  if (match == null) return false;
  final major = int.parse(match.group(1)!);
  final minor = int.parse(match.group(2)!);
  return major > 18 || (major == 18 && minor >= 4);
}
