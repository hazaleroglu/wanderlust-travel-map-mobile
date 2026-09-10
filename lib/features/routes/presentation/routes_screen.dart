import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';

class TravelRoute {
  const TravelRoute({
    required this.name,
    required this.start,
    required this.end,
    required this.stops,
  });
  final String name;
  final DateTime start;
  final DateTime end;
  final List<String> stops;

  TravelRoute copyWith({List<String>? stops}) => TravelRoute(
        name: name,
        start: start,
        end: end,
        stops: stops ?? this.stops,
      );
}

class RoutesNotifier extends Notifier<List<TravelRoute>> {
  @override
  List<TravelRoute> build() => [
        TravelRoute(
          name: 'İtalya Keşfi',
          start: DateTime.now().add(const Duration(days: 24)),
          end: DateTime.now().add(const Duration(days: 30)),
          stops: const ['Kolezyum', 'Trevi Çeşmesi', 'Pantheon'],
        ),
      ];

  void add(TravelRoute route) => state = [...state, route];

  void addStop(int routeIndex, String stop) {
    final route = state[routeIndex];
    final next = [...state]..[routeIndex] =
        route.copyWith(stops: [...route.stops, stop]);
    state = next;
  }

  void reorder(int routeIndex, int oldIndex, int newIndex) {
    final route = state[routeIndex];
    final stops = [...route.stops];
    final item = stops.removeAt(oldIndex);
    stops.insert(newIndex, item);
    final next = [...state]..[routeIndex] = route.copyWith(stops: stops);
    state = next;
  }
}

final routesProvider =
    NotifierProvider<RoutesNotifier, List<TravelRoute>>(RoutesNotifier.new);

class RoutesScreen extends ConsumerWidget {
  const RoutesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routes = ref.watch(routesProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
          children: [
            const AppPageHeader(
              title: 'Rotalarım',
              subtitle: 'Hayalini kur, planla, yola çık.',
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: () => _createRoute(context, ref),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Yeni Rota Oluştur'),
            ),
            const SizedBox(height: 24),
            const _SectionTitle('Yaklaşan Rotalar'),
            const SizedBox(height: 12),
            if (routes.isEmpty)
              const EmptyState(
                icon: Icons.route,
                title: 'Yeni bir macera planla',
                message:
                    'Tarihlerini seç, durakları ekle ve yolculuğunu oluştur.',
              )
            else
              ...routes.asMap().entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _RouteCard(
                        route: entry.value,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                RouteDetailScreen(routeIndex: entry.key),
                          ),
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Future<void> _createRoute(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Yeni rota',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            const Text(
              'Rotana bir isim ver. Durakları sonraki ekranda düzenleyebilirsin.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: name,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Rota adı',
                prefixIcon: Icon(Icons.map_outlined),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context, name.text.trim()),
              child: const Text('Rotayı Oluştur'),
            ),
          ],
        ),
      ),
    );
    if (result == null || result.isEmpty) return;
    ref.read(routesProvider.notifier).add(
          TravelRoute(
            name: result,
            start: DateTime.now().add(const Duration(days: 7)),
            end: DateTime.now().add(const Duration(days: 9)),
            stops: const [],
          ),
        );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      );
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.route, required this.onTap});
  final TravelRoute route;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(0),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            gradient: LinearGradient(
              colors: [
                AppColors.violet.withValues(alpha: .45),
                AppColors.cyan.withValues(alpha: .12),
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.flight_takeoff_rounded,
                color: AppColors.cyan,
                size: 30,
              ),
              const SizedBox(height: 32),
              Text(
                route.name,
                style:
                    const TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                '${route.start.day}.${route.start.month} – ${route.end.day}.${route.end.month}.${route.end.year}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 16),
                  const SizedBox(width: 6),
                  Text('${route.end.difference(route.start).inDays + 1} gün'),
                  const SizedBox(width: 20),
                  const Icon(Icons.location_on_outlined, size: 17),
                  const SizedBox(width: 5),
                  Text('${route.stops.length} yer'),
                  const Spacer(),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.cyan,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}

class RouteDetailScreen extends ConsumerWidget {
  const RouteDetailScreen({super.key, required this.routeIndex});
  final int routeIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final route = ref.watch(routesProvider)[routeIndex];
    return Scaffold(
      appBar:
          AppBar(title: Text(route.name), backgroundColor: Colors.transparent),
      body: Column(
        children: [
          Container(
            height: 190,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFF164568), Color(0xFF126A76)],
              ),
            ),
            child: Stack(
              children: [
                const Center(
                  child: Icon(
                    Icons.map_rounded,
                    size: 100,
                    color: Color(0x3342E5F5),
                  ),
                ),
                ...List.generate(
                  3,
                  (index) => Positioned(
                    left: 70.0 + index * 80,
                    top: 45.0 + (index % 2) * 50,
                    child: CircleAvatar(
                      backgroundColor: [
                        AppColors.cyan,
                        AppColors.violet,
                        AppColors.coral,
                      ][index],
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    '1. Gün',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _addStop(context, ref),
                  icon: const Icon(Icons.add),
                  label: const Text('Yer Ekle'),
                ),
              ],
            ),
          ),
          Expanded(
            child: route.stops.isEmpty
                ? const EmptyState(
                    icon: Icons.add_location_alt_outlined,
                    title: 'Bu gün henüz boş',
                    message: 'Gezmek istediğin ilk durağı ekle.',
                  )
                : ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: route.stops.length,
                    onReorderItem: (oldIndex, newIndex) => ref
                        .read(routesProvider.notifier)
                        .reorder(routeIndex, oldIndex, newIndex),
                    itemBuilder: (_, index) => Padding(
                      key: ValueKey('${route.stops[index]}-$index'),
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: AppColors.violet,
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    route.stops[index],
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${9 + index * 2}:00 · ${index + 1}.5 saat',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.drag_handle_rounded,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            child: FilledButton.icon(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Rota en kısa seyahat sürelerine göre optimize edildi.',
                  ),
                ),
              ),
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Rotayı Optimize Et'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addStop(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final stop = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yeni durak'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Örn. Vatikan Müzeleri',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
    if (stop == null || stop.isEmpty) return;
    ref.read(routesProvider.notifier).addStop(routeIndex, stop);
  }
}
