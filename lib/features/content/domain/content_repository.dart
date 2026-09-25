import 'package:wanderlust_mobile/features/content/domain/app_content.dart';

abstract interface class ContentRepository {
  Future<AppContent?> cached({required String locale});
  Future<AppContent> load({required String locale});
}
