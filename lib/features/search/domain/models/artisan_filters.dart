enum ArtisanSort {
  nearest('Nearest', 'distance', 'asc'),
  topRated('Top rated', 'rating', 'desc'),
  lowestPrice('Lowest price', 'price', 'asc'),
  fastestReply('Fastest reply', 'response_time', 'asc');

  const ArtisanSort(this.label, this.sortBy, this.sortOrder);

  final String label;
  final String sortBy;
  final String sortOrder;
}

/// How the customer wants an artisan list narrowed and ordered.
class ArtisanFilters {
  final ArtisanSort sort;
  final bool verifiedOnly;
  final double? minRating;
  final double? minPrice;
  final double? maxPrice;

  const ArtisanFilters({
    this.sort = ArtisanSort.nearest,
    this.verifiedOnly = false,
    this.minRating,
    this.minPrice,
    this.maxPrice,
  });

  /// Number of filters that hide artisans (sorting hides nobody).
  int get activeCount =>
      (verifiedOnly ? 1 : 0) +
      (minRating != null ? 1 : 0) +
      (minPrice != null || maxPrice != null ? 1 : 0);

  @override
  bool operator ==(Object other) =>
      other is ArtisanFilters &&
      other.sort == sort &&
      other.verifiedOnly == verifiedOnly &&
      other.minRating == minRating &&
      other.minPrice == minPrice &&
      other.maxPrice == maxPrice;

  @override
  int get hashCode =>
      Object.hash(sort, verifiedOnly, minRating, minPrice, maxPrice);
}
