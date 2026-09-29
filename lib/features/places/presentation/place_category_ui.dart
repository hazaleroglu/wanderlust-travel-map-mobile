import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';

/// UI labels and styling stay outside the domain model.
extension PlaceCategoryUi on PlaceCategory {
  String label(AppContent content) => content.text('category.$name');

  String get emoji => switch (this) {
        PlaceCategory.ancient => '🏛️',
        PlaceCategory.beach => '🌊',
        PlaceCategory.nature => '🏔️',
        PlaceCategory.mosque => '🕌',
        PlaceCategory.castle => '🏰',
        PlaceCategory.waterfall => '💧',
        PlaceCategory.museum => '🏺',
        PlaceCategory.city => '🌆',
        PlaceCategory.surf => '🏄',
        PlaceCategory.paragliding => '🪂',
        PlaceCategory.balloon => '🎈',
        PlaceCategory.safari => '🚜',
        PlaceCategory.rafting => '🛶',
        PlaceCategory.diving => '🤿',
        PlaceCategory.boat => '⛵',
        PlaceCategory.trekking => '🥾',
        PlaceCategory.adventure => '⚡',
      };

  int get colorValue => switch (this) {
        PlaceCategory.ancient => 0xFFC0392B,
        PlaceCategory.beach => 0xFF2980B9,
        PlaceCategory.nature => 0xFF27AE60,
        PlaceCategory.mosque => 0xFF8E44AD,
        PlaceCategory.castle => 0xFFD35400,
        PlaceCategory.waterfall => 0xFF2471A3,
        PlaceCategory.museum => 0xFFB7950B,
        PlaceCategory.city => 0xFF7D3C98,
        PlaceCategory.surf => 0xFF1ABC9C,
        PlaceCategory.paragliding => 0xFFD35400,
        PlaceCategory.balloon => 0xFFFF7675,
        PlaceCategory.safari => 0xFF9B59B6,
        PlaceCategory.rafting => 0xFF3498DB,
        PlaceCategory.diving => 0xFF16A085,
        PlaceCategory.boat => 0xFF34495E,
        PlaceCategory.trekking => 0xFF27AE60,
        PlaceCategory.adventure => 0xFFFF6B57,
      };
}
