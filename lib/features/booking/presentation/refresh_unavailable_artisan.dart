import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artisan_profile/presentation/providers/artisan_public_profile_providers.dart';
import '../../search/presentation/providers/all_artisans_provider.dart';
import '../../search/presentation/providers/nearby_artisans_provider.dart';
import '../../search/presentation/providers/search_artisans_by_query_provider.dart';

/// Drops cached copies that still show the artisan as bookable.
void refreshUnavailableArtisan(WidgetRef ref, String artisanId) {
  ref.invalidate(artisanPublicProfileProvider(artisanId));
  ref.invalidate(nearbyArtisansProvider);
  ref.invalidate(allArtisansProvider);
  ref.invalidate(searchArtisansByQueryProvider);
}
