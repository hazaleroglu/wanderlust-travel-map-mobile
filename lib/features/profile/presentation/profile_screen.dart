import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/core/countries/countries.dart';
import 'package:wanderlust_mobile/core/countries/country_picker.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/missions/presentation/missions_screen.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';
import 'package:wanderlust_mobile/features/profile/presentation/travel_passport_screen.dart';
import 'package:wanderlust_mobile/features/settings/presentation/app_settings_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;
    final content = ref.watch(appContentProvider).valueOrFallback;
    final places = ref.watch(allPlacesProvider).value ?? const [];
    final visited = places.where((place) => place.isVisited).toList();
    final cities = visited.map((place) => place.city).toSet().length;
    final countries = visited.map((place) => place.countryCode).toSet().length;
    final level = (visited.length ~/ 5) + 1;
    final avatarUrl = ref.watch(apiClientProvider).absoluteUrl(user?.avatarUrl);
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 105),
          children: [
            AppPageHeader(
              title: content.text('profile.title'),
              subtitle: content.text('profile.subtitle'),
              trailing: _EditableAvatar(
                radius: 22,
                imageUrl: avatarUrl,
                fallback: user?.avatar ?? '🧭',
                semanticsLabel: content.text('profile.changePhoto'),
                onTap: () => _changePhoto(context, ref),
              ),
            ),
            const SizedBox(height: 22),
            AppCard(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TravelPassportScreen(),
                ),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.workspace_premium_rounded,
                        color: AppColors.gold,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          content.text('profile.passport'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.label.copyWith(
                            color: AppColors.gold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ExcludeSemantics(
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.cyan.withValues(alpha: .12),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.cyan.withValues(alpha: .32),
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 15,
                            color: AppColors.cyan,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _EditableAvatar(
                        radius: 34,
                        imageUrl: avatarUrl,
                        fallback: user?.avatar ?? '🧭',
                        semanticsLabel: content.text('profile.changePhoto'),
                        onTap: () => _changePhoto(context, ref),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.displayName ??
                                  content.text('profile.defaultName'),
                              style: AppTypography.screenTitle,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              content.format('profile.level', {'level': level}),
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 9),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: (visited.length % 5) / 5,
                                minHeight: 6,
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                                color: AppColors.violet,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: _Stat(
                          icon: Icons.public,
                          value: '$countries',
                          label: content.text('profile.country'),
                          color: AppColors.cyan,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stat(
                          icon: Icons.location_city,
                          value: '$cities',
                          label: content.text('profile.city'),
                          color: AppColors.violet,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stat(
                          icon: Icons.place,
                          value: '${visited.length}',
                          label: content.text('profile.place'),
                          color: AppColors.coral,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    content.text('profile.achievements'),
                    style: AppTypography.cardTitle,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _Badge(
                        icon: Icons.flag_rounded,
                        label: content.text('profile.achievement.firstRoute'),
                        unlocked: visited.isNotEmpty,
                      ),
                      _Badge(
                        icon: Icons.account_balance_rounded,
                        label: content.text(
                          'profile.achievement.historyExplorer',
                        ),
                        unlocked: visited.any(
                          (place) => place.category.name == 'ancient',
                        ),
                      ),
                      _Badge(
                        icon: Icons.language_rounded,
                        label: content.text(
                          'profile.achievement.fiveCountries',
                        ),
                        unlocked: countries >= 5,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const MissionsEntryCard(),
            const SizedBox(height: 20),
            _ProfileTile(
              icon: Icons.person_outline,
              title: content.text('profile.accountInfo'),
              onTap: () => _info(
                context,
                ref,
                displayName: user?.displayName ?? '',
                email: user?.email ?? '',
                imageUrl: avatarUrl,
                fallback: user?.avatar ?? '🧭',
                level: level,
                countries: countries,
                cities: cities,
                places: visited.length,
                content: content,
              ),
            ),
            _ProfileTile(
              icon: Icons.shield_outlined,
              title: content.text('profile.privacy'),
              onTap: () => _privacy(context, ref, content),
            ),
            _ProfileTile(
              icon: Icons.language,
              title: content.text('profile.languageRegion'),
              value: settings.localeCode == 'en-US'
                  ? content.text('language.english')
                  : content.text('language.turkish'),
              onTap: () => _languageSettings(
                context,
                ref,
                settings,
                content,
              ),
            ),
            _ProfileTile(
              icon: Icons.dark_mode_outlined,
              title: content.text('profile.theme'),
              value: content.text('profile.theme.${settings.themeMode.name}'),
              onTap: () => _themeSettings(context, ref, settings, content),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _confirmLogout(context, ref),
              icon: const Icon(Icons.logout_rounded),
              label: Text(content.text('profile.logout')),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.coral,
                side: const BorderSide(color: AppColors.coral),
                minimumSize: const Size.fromHeight(50),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _themeSettings(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
    AppContent content,
  ) =>
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: Theme.of(context).colorScheme.surface,
        showDragHandle: true,
        builder: (_) => SafeArea(
          child: RadioGroup<ThemeMode>(
            groupValue: settings.themeMode,
            onChanged: (value) {
              if (value == null) return;
              ref.read(appSettingsProvider.notifier).setThemeMode(value);
              Navigator.pop(context);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: ThemeMode.values
                  .map(
                    (mode) => RadioListTile<ThemeMode>(
                      value: mode,
                      title: Text(content.text('profile.theme.${mode.name}')),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
        ),
      );

  Future<void> _privacy(
    BuildContext context,
    WidgetRef ref,
    AppContent content,
  ) async {
    final delete = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                content.text('profile.privacy'),
                style: AppTypography.screenTitle,
              ),
              const SizedBox(height: 10),
              Text(
                content.text('profile.privacyDescription'),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 22),
              OutlinedButton.icon(
                onPressed: () => _openLegalUrl(
                  context,
                  content,
                  'https://wanderlusttravelguide.com/privacy.html',
                ),
                icon: const Icon(Icons.privacy_tip_outlined),
                label: Text(content.text('profile.privacyPolicy')),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _openLegalUrl(
                  context,
                  content,
                  'https://wanderlusttravelguide.com/terms.html',
                ),
                icon: const Icon(Icons.description_outlined),
                label: Text(content.text('profile.termsOfUse')),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _openLegalUrl(
                  context,
                  content,
                  'https://wanderlusttravelguide.com/support.html',
                ),
                icon: const Icon(Icons.support_agent_outlined),
                label: Text(content.text('profile.support')),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.delete_forever_outlined),
                label: Text(content.text('profile.deleteAccount')),
                style:
                    OutlinedButton.styleFrom(foregroundColor: AppColors.coral),
              ),
            ],
          ),
        ),
      ),
    );
    if (delete != true || !context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(content.text('profile.deleteAccountTitle')),
        content: Text(content.text('profile.deleteAccountMessage')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(content.text('common.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(content.text('profile.deleteAccount')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).deleteAccount();
    }
  }

  Future<void> _openLegalUrl(
    BuildContext context,
    AppContent content,
    String url,
  ) async {
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      showAppNotice(
        context,
        content.text('profile.linkOpenError'),
        tone: AppNoticeTone.error,
      );
    }
  }

  Future<void> _languageSettings(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
    AppContent content,
  ) =>
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: Theme.of(context).colorScheme.surface,
        showDragHandle: true,
        builder: (_) => SafeArea(
          child: RadioGroup<String>(
            groupValue: settings.localeCode,
            onChanged: (value) {
              if (value == null) return;
              ref.read(appSettingsProvider.notifier).setLocale(value);
              Navigator.pop(context);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioListTile<String>(
                  value: 'tr-TR',
                  title: Text(content.text('language.turkish')),
                ),
                RadioListTile<String>(
                  value: 'en-US',
                  title: Text(content.text('language.english')),
                ),
              ],
            ),
          ),
        ),
      );

  Future<void> _changePhoto(BuildContext context, WidgetRef ref) async {
    XFile? image;
    try {
      image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
    } on PlatformException {
      if (!context.mounted) return;
      showAppNotice(
        context,
        ref
            .read(appContentProvider)
            .valueOrFallback
            .text('profile.photoPickerError'),
        tone: AppNoticeTone.error,
      );
      return;
    }
    if (image == null) return;
    final selectedImage = image;
    final bytes = await selectedImage.readAsBytes();
    if (!context.mounted) return;
    if (bytes.length > 5 * 1024 * 1024) {
      showAppNotice(
        context,
        ref
            .read(appContentProvider)
            .valueOrFallback
            .text('profile.photoTooLarge'),
        tone: AppNoticeTone.warning,
      );
      return;
    }
    try {
      await ref.read(authControllerProvider.notifier).uploadAvatar(
            bytes,
            filename: selectedImage.name,
          );
      if (!context.mounted) return;
      showAppNotice(
        context,
        ref
            .read(appContentProvider)
            .valueOrFallback
            .text('profile.photoUpdated'),
        tone: AppNoticeTone.success,
      );
    } catch (error) {
      if (!context.mounted) return;
      showAppNotice(
        context,
        ref.read(appContentProvider).valueOrFallback.format(
          'profile.photoUploadError',
          {'error': error},
        ),
        tone: AppNoticeTone.error,
      );
    }
  }

  Future<void> _info(
    BuildContext context,
    WidgetRef ref, {
    required String displayName,
    required String email,
    required String? imageUrl,
    required String fallback,
    required int level,
    required int countries,
    required int cities,
    required int places,
    required AppContent content,
  }) async {
    final rootContext = context;
    var saving = false;
    String? validationError;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (sheetContext) => _TextControllerScope(
        initialText: displayName,
        builder: (context, nameController) => StatefulBuilder(
          builder: (context, setSheetState) {
            final normalizedName = nameController.text.trim();
            final hasChanges = normalizedName != displayName.trim();
            return FractionallySizedBox(
              heightFactor: .74,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  22,
                  4,
                  22,
                  24 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      content.text('profile.accountInfo'),
                      style: AppTypography.screenTitle,
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF061525), Color(0xFF123A58)],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppColors.cyan.withValues(alpha: .42),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.explore_rounded,
                                color: AppColors.cyan,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                content.text('profile.travelerIdentity'),
                                style: AppTypography.label.copyWith(
                                  color: AppColors.cyan,
                                  letterSpacing: 1.5,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'W·${level.toString().padLeft(2, '0')}',
                                style: AppTypography.label.copyWith(
                                  color: Colors.white54,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              _EditableAvatar(
                                radius: 31,
                                imageUrl: imageUrl,
                                fallback: fallback,
                                semanticsLabel:
                                    content.text('profile.changePhoto'),
                                onTap: () async {
                                  Navigator.pop(sheetContext);
                                  await _changePhoto(rootContext, ref);
                                },
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      nameController.text.trim().isEmpty
                                          ? content.text('profile.defaultName')
                                          : nameController.text.trim(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          AppTypography.sectionTitle.copyWith(
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      content.text('profile.identityReady'),
                                      style: AppTypography.supporting.copyWith(
                                        color: Color(0xFFB8CAD8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              _IdentityStat(
                                value: '$countries',
                                label: content.text('profile.country'),
                              ),
                              _IdentityStat(
                                value: '$cities',
                                label: content.text('profile.city'),
                              ),
                              _IdentityStat(
                                value: '$places',
                                label: content.text('profile.place'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    TextField(
                      controller: nameController,
                      maxLength: 80,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: content.text('profile.displayName'),
                        hintText: content.text('profile.displayNameHint'),
                        errorText: validationError,
                        prefixIcon: const Icon(Icons.badge_outlined),
                      ),
                      onChanged: (_) => setSheetState(() {
                        validationError = null;
                      }),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      readOnly: true,
                      key: ValueKey(email),
                      decoration: InputDecoration(
                        labelText: content.text('profile.email'),
                        prefixIcon: const Icon(Icons.mail_outline_rounded),
                        hintText: email,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Consumer(
                      builder: (context, ref, _) {
                        final country = countryByCode(
                          ref.watch(authControllerProvider).value?.homeCountry,
                        );
                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () async {
                            final picked = await showCountryPicker(
                              context,
                              content: content,
                              selectedCode: country?.code,
                            );
                            if (picked == null) return;
                            try {
                              await ref
                                  .read(authControllerProvider.notifier)
                                  .updateHomeCountry(picked.code);
                              if (!rootContext.mounted) return;
                              showAppNotice(
                                rootContext,
                                content.text('profile.countryUpdated'),
                                tone: AppNoticeTone.success,
                              );
                            } catch (_) {
                              if (!rootContext.mounted) return;
                              showAppNotice(
                                rootContext,
                                content.text('profile.countryUpdateError'),
                                tone: AppNoticeTone.error,
                              );
                            }
                          },
                          child: InputDecorator(
                            isEmpty: country == null,
                            decoration: InputDecoration(
                              labelText: content.text('auth.country.label'),
                              prefixIcon: country == null
                                  ? const Icon(Icons.public_rounded)
                                  : Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Text(
                                        country.flag,
                                        style: AppTypography.emojiSmall,
                                      ),
                                    ),
                              suffixIcon: const Icon(Icons.expand_more_rounded),
                            ),
                            child: Text(
                              country?.name(content.locale) ?? '',
                              style: AppTypography.body,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: saving || !hasChanges
                          ? null
                          : () async {
                              final name = nameController.text.trim();
                              if (name.length < 2) {
                                setSheetState(() {
                                  validationError = content.text(
                                    'auth.validation.name',
                                  );
                                });
                                return;
                              }
                              setSheetState(() => saving = true);
                              try {
                                await ref
                                    .read(authControllerProvider.notifier)
                                    .updateDisplayName(name);
                                if (!sheetContext.mounted) return;
                                Navigator.pop(sheetContext);
                                if (!rootContext.mounted) return;
                                showAppNotice(
                                  rootContext,
                                  content.text('profile.nameUpdated'),
                                  tone: AppNoticeTone.success,
                                );
                              } catch (_) {
                                if (!sheetContext.mounted) return;
                                setSheetState(() => saving = false);
                                if (!rootContext.mounted) return;
                                showAppNotice(
                                  rootContext,
                                  content.text('profile.nameUpdateError'),
                                  tone: AppNoticeTone.error,
                                );
                              }
                            },
                      icon: saving
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(content.text('profile.saveChanges')),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final content = ref.read(appContentProvider).valueOrFallback;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(content.text('profile.logoutTitle')),
        content: Text(content.text('profile.logoutMessage')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(content.text('common.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(content.text('profile.logout')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }
}

class _EditableAvatar extends StatelessWidget {
  const _EditableAvatar({
    required this.radius,
    required this.imageUrl,
    required this.fallback,
    required this.semanticsLabel,
    required this.onTap,
  });

  final double radius;
  final String? imageUrl;
  final String fallback;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: semanticsLabel,
        child: GestureDetector(
          onTap: onTap,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              UserAvatar(
                radius: radius,
                imageUrl: imageUrl,
                fallback: fallback,
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: radius * .72,
                  height: radius * .72,
                  decoration: BoxDecoration(
                    color: AppColors.cyan,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 2),
                  ),
                  child: Icon(
                    Icons.camera_alt_rounded,
                    size: radius * .38,
                    color: AppColors.background,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _TextControllerScope extends StatefulWidget {
  const _TextControllerScope({
    required this.initialText,
    required this.builder,
  });

  final String initialText;
  final Widget Function(BuildContext, TextEditingController) builder;

  @override
  State<_TextControllerScope> createState() => _TextControllerScopeState();
}

class _TextControllerScopeState extends State<_TextControllerScope> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controller);
}

class _IdentityStat extends StatelessWidget {
  const _IdentityStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(
              value,
              style: AppTypography.cardTitle.copyWith(
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      );
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 5),
            Text(
              value,
              style: AppTypography.sectionTitle,
            ),
            Text(
              label,
              style: AppTypography.label.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.label,
    required this.unlocked,
  });
  final IconData icon;
  final String label;
  final bool unlocked;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Opacity(
          opacity: unlocked ? 1 : .35,
          child: Column(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: AppColors.gold.withValues(alpha: .15),
                child: Icon(icon, color: AppColors.gold),
              ),
              const SizedBox(height: 7),
              Text(
                label,
                textAlign: TextAlign.center,
                style: AppTypography.caption,
              ),
            ],
          ),
        ),
      );
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
  });
  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          onTap: onTap,
          child: Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.bodyStrong,
                ),
              ),
              if (value != null)
                Text(
                  value!,
                  style: AppTypography.supporting.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      );
}
