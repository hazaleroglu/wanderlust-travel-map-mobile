import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';

/// When the user marked each place visited, for stamp dates.
final visitedDatesProvider = FutureProvider<Map<String, DateTime>>((ref) async {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return const {};
  final response = await ref.read(apiClientProvider).get('/me/visited');
  return {
    for (final row in response.data as List<dynamic>)
      if ((row as Map<String, dynamic>)['visitedAt'] case final String at)
        row['placeId'] as String: DateTime.parse(at).toLocal(),
  };
});
