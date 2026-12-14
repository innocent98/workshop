import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../client_home/domain/models/artisan.dart';
import '../../data/models/search_request.dart';
import '../../domain/models/artisan_filters.dart';
import 'nearby_artisans_provider.dart';
import 'service_location_provider.dart';

/// Auto-disposed so an empty or failed result is never cached: leaving and
/// re-entering the screen fetches again.
final allArtisansProvider = FutureProvider.autoDispose
    .family<List<Artisan>, ArtisanFilters>((ref, filters) async {
      final origin = await ref.watch(searchOriginProvider.future);
      final repository = ref.watch(searchRepositoryProvider);

      return repository.searchArtisans(
        SearchArtisansRequest(
          latitude: origin.latitude,
          longitude: origin.longitude,
          radiusKm: 100.0,
          filters: filters,
          pageSize: 100,
        ),
      );
    });
