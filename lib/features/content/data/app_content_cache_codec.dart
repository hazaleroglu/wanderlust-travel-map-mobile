import 'dart:convert';

import 'package:wanderlust_mobile/features/content/domain/app_content.dart';

class AppContentCacheCodec {
  const AppContentCacheCodec();

  String encode(AppContent content) => jsonEncode({
        'version': content.version,
        'entries': content.entries,
      });

  AppContent? decode(String raw) {
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return AppContent.fromRemote(
        entries: Map<String, dynamic>.from(json['entries'] as Map),
        version: json['version']?.toString() ?? 'cached',
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
