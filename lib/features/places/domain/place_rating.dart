class PlaceRating {
  const PlaceRating({
    required this.available,
    required this.source,
    this.rating,
    this.ratingCount = 0,
    this.mapsUrl,
  });

  factory PlaceRating.fromJson(Map<dynamic, dynamic> json) => PlaceRating(
        available: json['available'] == true,
        source: json['source']?.toString() ?? 'google_maps',
        rating: (json['rating'] as num?)?.toDouble(),
        ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
        mapsUrl: json['mapsUrl']?.toString(),
      );

  final bool available;
  final String source;
  final double? rating;
  final int ratingCount;
  final String? mapsUrl;
}
