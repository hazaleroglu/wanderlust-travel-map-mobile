import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';

/// Blocks the app until the user installs a supported version.
class ForceUpdateScreen extends ConsumerWidget {
  const ForceUpdateScreen({required this.storeUrl, super.key});

  final String? storeUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final url = storeUrl;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const WanderlustMark(size: 64),
                  const SizedBox(height: 24),
                  Text(
                    content.text('forceUpdate.title'),
                    textAlign: TextAlign.center,
                    style: AppTypography.screenTitle,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    content.text('forceUpdate.message'),
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyLarge.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 28),
                  if (url != null)
                    FilledButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(url),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(Icons.system_update_rounded),
                      label: Text(content.text('forceUpdate.action')),
                    )
                  else
                    Text(
                      content.text('forceUpdate.storeHint'),
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyStrong,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
