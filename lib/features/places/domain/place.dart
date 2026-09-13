enum PlaceCategory {
  ancient('Tarihi', '🏛️', 0xFFC0392B),
  beach('Deniz & Plaj', '🌊', 0xFF2980B9),
  nature('Doğal', '🏔️', 0xFF27AE60),
  mosque('Dini', '🕌', 0xFF8E44AD),
  castle('Kale & Saray', '🏰', 0xFFD35400),
  waterfall('Su & Göl', '💧', 0xFF2471A3),
  museum('Müze', '🏺', 0xFFB7950B),
  city('Tarihi Şehir', '🌆', 0xFF7D3C98),
  surf('Sörf & Kitesurf', '🏄', 0xFF1ABC9C),
  paragliding('Yamaç Paraşütü', '🪂', 0xFFD35400),
  balloon('Balon Seyri', '🎈', 0xFFFF7675),
  safari('Jeep & ATV Safari', '🚜', 0xFF9B59B6),
  rafting('Rafting & Kano', '🛶', 0xFF3498DB),
  diving('Dalış & Su Altı', '🤿', 0xFF16A085),
  boat('Tekne & Mavi Tur', '⛵', 0xFF34495E),
  trekking('Trekking & Yürüyüş', '🥾', 0xFF27AE60),
  adventure('Diğer Macera', '🧭', 0xFF7F8C8D);

  const PlaceCategory(this.label, this.emoji, this.colorValue);
  final String label;
  final String emoji;
  final int colorValue;

  static PlaceCategory fromWire(String value) => values.firstWhere(
        (category) => category.name == value,
        orElse: () => PlaceCategory.adventure,
      );
}

class PlaceImage {
  const PlaceImage({
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.sourcePageUrl,
    required this.source,
    this.authorName,
    this.authorUrl,
    this.licenseName,
    this.licenseUrl,
  });

  final String imageUrl;
  final String thumbnailUrl;
  final String sourcePageUrl;
  final String source;
  final String? authorName;
  final String? authorUrl;
  final String? licenseName;
  final String? licenseUrl;

  String get previewUrl => thumbnailUrl;

  String get galleryUrl => thumbnailUrl.replaceFirst(
        RegExp(r'/\d+px-'),
        '/500px-',
      );

  factory PlaceImage.fromJson(Map<dynamic, dynamic> json) => PlaceImage(
        imageUrl: json['imageUrl'] as String,
        thumbnailUrl: json['thumbnailUrl'] as String,
        sourcePageUrl: json['sourcePageUrl'] as String,
        source: json['source'] as String,
        authorName: json['authorName'] as String?,
        authorUrl: json['authorUrl'] as String?,
        licenseName: json['licenseName'] as String?,
        licenseUrl: json['licenseUrl'] as String?,
      );
}

class Place {
  const Place({
    required this.id,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.city,
    required this.countryCode,
    required this.description,
    required this.searchText,
    this.tip,
    this.experience,
    this.thumbnailUrl,
    this.isFavorite = false,
    this.isVisited = false,
  });

  final String id;
  final String name;
  final PlaceCategory category;
  final double latitude;
  final double longitude;
  final String city;
  final String countryCode;
  final String description;
  final String searchText;
  final String? tip;
  final String? experience;
  final String? thumbnailUrl;
  final bool isFavorite;
  final bool isVisited;

  Place copyWith({bool? isFavorite, bool? isVisited}) => Place(
        id: id,
        name: name,
        category: category,
        latitude: latitude,
        longitude: longitude,
        city: city,
        countryCode: countryCode,
        description: description,
        searchText: searchText,
        tip: tip,
        experience: experience,
        thumbnailUrl: thumbnailUrl,
        isFavorite: isFavorite ?? this.isFavorite,
        isVisited: isVisited ?? this.isVisited,
      );
}
