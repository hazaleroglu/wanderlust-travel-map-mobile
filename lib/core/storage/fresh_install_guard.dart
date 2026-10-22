import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/database/database_provider.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';

const _installMarkerKey = 'install.marker.v1';

/// iOS keeps Keychain items after the app is deleted, while the app sandbox
/// (and therefore the Drift database) is removed. A database without the
/// install marker means this is a fresh install, so stale tokens and the
/// onboarding flag from a previous installation are discarded before use.
/// Android clears secure storage on uninstall (backups are disabled), so the
/// guard only runs on iOS.
final freshInstallGuardProvider = FutureProvider<void>((ref) async {
  if (!Platform.isIOS) return;
  final database = ref.watch(databaseProvider);
  if (await database.metadataValue(_installMarkerKey) != null) return;

  // Installs that predate the marker already hold synchronized places; they
  // are upgrades, not fresh installs, and must keep their session.
  final isUpgrade = await database.placeCount() > 0;
  if (!isUpgrade) await ref.read(secureStorageProvider).deleteAll();
  await database.setMetadataValue(_installMarkerKey, 'true');
});
