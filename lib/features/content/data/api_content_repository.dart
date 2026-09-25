import 'dart:io';

import 'package:wanderlust_mobile/core/database/app_database.dart';
import 'package:wanderlust_mobile/core/network/api_client.dart';
import 'package:wanderlust_mobile/features/content/data/app_content_cache_codec.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/domain/content_repository.dart';

class ApiContentRepository implements ContentRepository {
  ApiContentRepository(this._database, this._api);

  final AppDatabase _database;
  final ApiClient _api;
  static const _codec = AppContentCacheCodec();

  String get _platform => Platform.isIOS ? 'ios' : 'android';

  @override
  Future<AppContent> load({required String locale}) async {
    final cacheKey = 'remoteContent.$locale.$_platform';
    final cachedContent = await _readCache(cacheKey);
    try {
      final response = await _api.get(
        '/content?locale=${Uri.encodeQueryComponent(locale)}&platform=$_platform',
        authenticated: false,
      );
      final json = Map<String, dynamic>.from(response.data as Map);
      final entries = Map<String, dynamic>.from(json['entries'] as Map);
      final content = AppContent.fromRemote(
        entries: entries,
        version: json['version']?.toString() ?? 'unknown',
      );
      await _database.setMetadataValue(
        cacheKey,
        _codec.encode(content),
      );
      return content;
    } on ApiException {
      return cachedContent ?? AppContent.fallback;
    }
  }

  @override
  Future<AppContent?> cached({required String locale}) =>
      _readCache('remoteContent.$locale.$_platform');

  Future<AppContent?> _readCache(String key) async {
    final raw = await _database.metadataValue(key);
    if (raw == null) return null;
    return _codec.decode(raw);
  }
}
