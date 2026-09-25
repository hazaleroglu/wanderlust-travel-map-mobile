enum PlaceCategory {
  ancient,
  beach,
  nature,
  mosque,
  castle,
  waterfall,
  museum,
  city,
  surf,
  paragliding,
  balloon,
  safari,
  rafting,
  diving,
  boat,
  trekking,
  adventure;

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
