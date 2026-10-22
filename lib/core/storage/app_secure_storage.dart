import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Adds a one-time migration path for values written with the former iOS
/// Keychain accessibility setting.
///
/// Keychain item uniqueness does not include `kSecAttrAccessible`. Asking the
/// plugin to write a key that already exists with a different accessibility
/// value can therefore return `errSecDuplicateItem` (-25299). This wrapper
/// reads and removes the legacy item before retrying with the current,
/// device-bound setting.
class AppSecureStorage {
  const AppSecureStorage(this._storage);

  static const _legacyIosOptions = IOSOptions(
    accessibility: KeychainAccessibility.unlocked,
  );

  final FlutterSecureStorage _storage;

  Future<String?> read({required String key}) async {
    final value = await _storage.read(key: key);
    if (value != null || !Platform.isIOS) return value;

    final legacyValue = await _storage.read(
      key: key,
      iOptions: _legacyIosOptions,
    );
    if (legacyValue == null) return null;

    await _replaceLegacyValue(key: key, value: legacyValue);
    return legacyValue;
  }

  Future<void> write({required String key, required String value}) async {
    try {
      await _storage.write(key: key, value: value);
    } on PlatformException catch (error) {
      if (!Platform.isIOS || !_isDuplicateItem(error)) rethrow;
      await _replaceLegacyValue(key: key, value: value);
    }
  }

  Future<void> delete({required String key}) async {
    await _storage.delete(key: key);
    if (Platform.isIOS) {
      await _storage.delete(key: key, iOptions: _legacyIosOptions);
    }
  }

  Future<void> deleteAll() async {
    await _storage.deleteAll();
    if (Platform.isIOS) {
      await _storage.deleteAll(iOptions: _legacyIosOptions);
    }
  }

  Future<void> _replaceLegacyValue({
    required String key,
    required String value,
  }) async {
    await _storage.delete(key: key, iOptions: _legacyIosOptions);
    await _storage.write(key: key, value: value);
  }

  bool _isDuplicateItem(PlatformException error) {
    final description = '${error.code} ${error.message} ${error.details}';
    return description.contains('-25299') ||
        description.toLowerCase().contains('already exists');
  }
}
