import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../client_home/domain/models/artisan.dart';
import '../../../services/presentation/providers/services_provider.dart';
import '../../data/models/search_request.dart';
import '../../domain/models/artisan_filters.dart';
import 'nearby_artisans_provider.dart';
import 'service_location_provider.dart';

typedef ArtisanQuery = ({String query, ArtisanFilters filters});

/// Auto-disposed so an empty or failed search is never cached: leaving and
/// re-entering the results screen fetches again.
final searchArtisansByQueryProvider = FutureProvider.autoDispose
    .family<List<Artisan>, ArtisanQuery>((ref, input) async {
      final query = input.query.trim().toLowerCase();
      final origin = await ref.watch(searchOriginProvider.future);
      final services = await ref.watch(servicesProvider.future);
      final repository = ref.watch(searchRepositoryProvider);

      final matchedServiceIds = query.isEmpty
          ? <String>[]
          : services
                .where(
                  (service) =>
                      service.name.toLowerCase().contains(query) ||
                      (service.categoryName?.toLowerCase().contains(query) ??
                          false),
                )
                .map((service) => service.id)
                .toList();

      final request = SearchArtisansRequest(
        latitude: origin.latitude,
        longitude: origin.longitude,
        radiusKm: 100.0,
        filters: input.filters,
        pageSize: 100,
        serviceIds: matchedServiceIds.isEmpty ? null : matchedServiceIds,
      );

      final artisans = await repository.searchArtisans(request);

      // Client-side name-text matching fallback when no service name matched.
      if (query.isEmpty || matchedServiceIds.isNotEmpty) return artisans;
      return artisans.where((artisan) {
        return artisan.name.toLowerCase().contains(query) ||
            artisan.service.toLowerCase().contains(query);
      }).toList();
    });
