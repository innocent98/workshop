import '../../domain/models/artisan_filters.dart';

class SearchArtisansRequest {
  final double latitude;
  final double longitude;
  final double radiusKm;
  final ArtisanFilters filters;
  final int? pageSize;
  final List<String>? serviceIds;

  const SearchArtisansRequest({
    required this.latitude,
    required this.longitude,
    this.radiusKm = 10.0,
    this.filters = const ArtisanFilters(),
    this.pageSize,
    this.serviceIds,
  });

  Map<String, dynamic> toQueryParameters() {
    final clampedRadius = radiusKm.clamp(0.1, 100.0);

    final params = <String, dynamic>{
      'latitude': latitude,
      'longitude': longitude,
      'radius_km': clampedRadius,
      'verified_only': filters.verifiedOnly,
      'sort_by': filters.sort.sortBy,
      'sort_order': filters.sort.sortOrder,
    };

    if (filters.minRating != null) params['min_rating'] = filters.minRating;
    if (filters.minPrice != null) params['min_hourly_rate'] = filters.minPrice;
    if (filters.maxPrice != null) params['max_hourly_rate'] = filters.maxPrice;
    if (pageSize != null) params['page_size'] = pageSize;
    if (serviceIds != null && serviceIds!.isNotEmpty) {
      params['service_ids'] = serviceIds!.join(',');
    }

    return params;
  }
}
