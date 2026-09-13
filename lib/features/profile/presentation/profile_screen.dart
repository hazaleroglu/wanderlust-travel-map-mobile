import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;
    final places = ref.watch(allPlacesProvider).value ?? const [];
    final visited = places.where((place) => place.isVisited).toList();
    final cities = visited.map((place) => place.city).toSet().length;
    final countries = visited.map((place) => place.countryCode).toSet().length;
    final level = (visited.length ~/ 5) + 1;
    final avatarUrl = ref.watch(apiClientProvider).absoluteUrl(user?.avatarUrl);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 105),
          children: [
            AppPageHeader(
              title: 'Profil',
              subtitle: 'Hikayelerin burada birikir.',
              trailing: _EditableAvatar(
                radius: 22,
                imageUrl: avatarUrl,
                fallback: user?.avatar ?? '🧭',
                onTap: () => _changePhoto(context, ref),
              ),
            ),
            const SizedBox(height: 22),
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.workspace_premium_rounded,
                        color: AppColors.gold,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'SEYAHAT PASAPORTUM',
                        style: TextStyle(
                          color: AppColors.gold,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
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
                        onTap: () => _changePhoto(context, ref),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.displayName ?? 'Gezgin',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Gezgin Kaşif · Seviye $level',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 9),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: (visited.length % 5) / 5,
                                minHeight: 6,
                                backgroundColor: AppColors.surface,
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
                          label: 'Ülke',
                          color: AppColors.cyan,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stat(
                          icon: Icons.location_city,
                          value: '$cities',
                          label: 'Şehir',
                          color: AppColors.violet,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stat(
                          icon: Icons.place,
                          value: '${visited.length}',
                          label: 'Yer',
                          color: AppColors.coral,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Başarılar',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _Badge(
                        icon: Icons.flag_rounded,
                        label: 'İlk Rota',
                        unlocked: visited.isNotEmpty,
                      ),
                      _Badge(
                        icon: Icons.account_balance_rounded,
                        label: 'Tarih Kaşifi',
                        unlocked: visited.any(
                          (place) => place.category.name == 'ancient',
                        ),
                      ),
                      _Badge(
                        icon: Icons.language_rounded,
                        label: '5 Ülke',
                        unlocked: countries >= 5,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _ProfileTile(
              icon: Icons.person_outline,
              title: 'Hesap Bilgileri',
              onTap: () => _info(context, user?.email ?? ''),
            ),
            _ProfileTile(
              icon: Icons.notifications_none,
              title: 'Bildirimler',
              onTap: () => _comingSoon(context),
            ),
            _ProfileTile(
              icon: Icons.shield_outlined,
              title: 'Gizlilik ve Güvenlik',
              onTap: () => _comingSoon(context),
            ),
            _ProfileTile(
              icon: Icons.map_outlined,
              title: 'Harita Tercihleri',
              onTap: () => _comingSoon(context),
            ),
            _ProfileTile(
              icon: Icons.language,
              title: 'Dil ve Bölge',
              value: 'Türkçe',
              onTap: () => _comingSoon(context),
            ),
            _ProfileTile(
              icon: Icons.dark_mode_outlined,
              title: 'Tema',
              value: 'Koyu Tema',
              onTap: () => _comingSoon(context),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _confirmLogout(context, ref),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Çıkış Yap'),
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

  void _comingSoon(BuildContext context) =>
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu ayar yakında kullanılabilir olacak.'),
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Fotoğraf seçici açılamadı. Uygulamayı tamamen kapatıp yeniden açın.',
          ),
        ),
      );
      return;
    }
    if (image == null) return;
    final selectedImage = image;
    final bytes = await selectedImage.readAsBytes();
    if (!context.mounted) return;
    if (bytes.length > 5 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fotoğraf en fazla 5 MB olabilir.')),
      );
      return;
    }
    try {
      await ref.read(authControllerProvider.notifier).uploadAvatar(
            bytes,
            filename: selectedImage.name,
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil fotoğrafı güncellendi.')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fotoğraf yüklenemedi: $error')),
      );
    }
  }

  void _info(BuildContext context, String email) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppColors.card,
        builder: (_) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hesap Bilgileri',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 18),
              const Text(
                'E-posta',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 5),
              Text(
                email,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      );

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Çıkış yapılsın mı?'),
        content: const Text('Bu cihazdaki oturumun kapatılacak.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Çıkış Yap'),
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
    required this.onTap,
  });

  final double radius;
  final String? imageUrl;
  final String fallback;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Profil fotoğrafını değiştir',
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
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            Text(
              label,
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 11),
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
                style:
                    const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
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
              Icon(icon, color: AppColors.textSecondary),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (value != null)
                Text(
                  value!,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      );
}
