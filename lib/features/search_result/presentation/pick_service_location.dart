import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';

import '../../../core/providers/location_provider.dart';
import '../../../core/utils/address_text.dart';
import '../../client_profile/presentation/providers/client_profile_provider.dart';
import '../../search/domain/models/service_location.dart';
import '../../search/presentation/providers/service_location_provider.dart';
import 'pages/service_location_picker_page.dart';

/// Lets the customer override the detected location. The choice applies to
/// every artisan list at once and is saved to their profile.
Future<void> pickServiceLocation(BuildContext context, WidgetRef ref) async {
  final origin = await ref.read(searchOriginProvider.future);
  if (!context.mounted) return;

  final saved = ref.read(clientProfileProvider).asData?.value;
  final address = usableAddress(
    ref.read(serviceLocationOverrideProvider)?.address ??
        saved?.locationAddress,
  );
  final picked = await Navigator.of(context).push<ServiceLocationSelection>(
    MaterialPageRoute(
      builder: (_) => ServiceLocationPickerPage(
        initialLatitude: origin.latitude,
        initialLongitude: origin.longitude,
        initialAddress: address.isEmpty ? null : address,
      ),
    ),
  );
  if (picked == null || !context.mounted) return;

  ref.read(serviceLocationOverrideProvider.notifier).choose(picked);

  try {
    await ref
        .read(clientProfileRemoteDataSourceProvider)
        .updateMyLocation(
          latitude: picked.latitude,
          longitude: picked.longitude,
          address: picked.address,
        );
    if (context.mounted) ref.invalidate(clientProfileProvider);
  } catch (e) {
    // The lists already use the chosen location; only the saved copy is stale.
    Logger().w('Could not save the chosen location to the profile: $e');
  }
}

/// The line shown to the customer for where artisan lists are searched from.
String watchServiceLocationLabel(WidgetRef ref) {
  final chosen = ref.watch(serviceLocationOverrideProvider);
  if (chosen != null) {
    final address = usableAddress(chosen.address);
    return address.isEmpty ? 'Chosen location' : address;
  }

  final profile = ref.watch(clientProfileProvider).asData?.value;
  final device = ref.watch(locationProvider).asData?.value;
  if (device != null &&
      device.isUsingFallback &&
      profile?.locationLatitude == null) {
    return 'Location is off, showing Lagos';
  }
  final address = usableAddress(profile?.locationAddress);
  return address.isEmpty ? 'Current location' : address;
}
