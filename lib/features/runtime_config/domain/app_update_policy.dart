/// Minimum supported app version and store link for one platform, managed
/// remotely through `/config` so outdated installs can be required to update.
class AppUpdatePolicy {
  const AppUpdatePolicy({this.minimumVersion, this.storeUrl});

  static const none = AppUpdatePolicy();

  final String? minimumVersion;
  final String? storeUrl;

  factory AppUpdatePolicy.fromJson(Object? json) {
    if (json is! Map) return none;
    final minimum = json['minimumVersion'];
    final store = json['storeUrl'];
    return AppUpdatePolicy(
      minimumVersion: minimum is String && parseAppVersion(minimum) != null
          ? minimum
          : null,
      storeUrl: store is String && store.startsWith('https://') ? store : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'minimumVersion': minimumVersion,
        'storeUrl': storeUrl,
      };

  /// Whether [installedVersion] is older than the minimum. Unparseable
  /// versions never block the app.
  bool requiresUpdate(String installedVersion) {
    final minimum = parseAppVersion(minimumVersion ?? '');
    final installed = parseAppVersion(installedVersion);
    if (minimum == null || installed == null) return false;
    for (var index = 0; index < 3; index++) {
      if (installed[index] != minimum[index]) {
        return installed[index] < minimum[index];
      }
    }
    return false;
  }
}

/// Parses the `major.minor.patch` part of a version such as `1.2.3+45`.
List<int>? parseAppVersion(String value) {
  final match = RegExp(r'^(\d+)\.(\d+)\.(\d+)').firstMatch(value.trim());
  if (match == null) return null;
  return [
    for (var group = 1; group <= 3; group++) int.parse(match.group(group)!),
  ];
}
