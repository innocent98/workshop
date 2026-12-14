import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../client_home/domain/models/artisan.dart';
import '../../data/models/search_request.dart';
import '../../data/repositories/search_repository_impl.dart';
import '../../domain/models/artisan_filters.dart';
import '../../domain/repositories/search_repository.dart';
import 'service_location_provider.dart';

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  return SearchRepositoryImpl();
});

final nearbyArtisansProvider = FutureProvider<List<Artisan>>((ref) async {
  final origin = await ref.watch(searchOriginProvider.future);
  final repository = ref.watch(searchRepositoryProvider);

  return repository.searchArtisans(
    SearchArtisansRequest(
      latitude: origin.latitude,
      longitude: origin.longitude,
      radiusKm: 10.0,
      filters: const ArtisanFilters(verifiedOnly: true),
    ),
  );
});
