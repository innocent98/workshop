import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/location_provider.dart';
import '../../../client_profile/presentation/providers/client_profile_provider.dart';
import '../../domain/models/service_location.dart';

/// The location the customer picked over auto-detect, for this session.
class ServiceLocationOverride extends Notifier<ServiceLocationSelection?> {
  @override
  ServiceLocationSelection? build() => null;

  void choose(ServiceLocationSelection selection) => state = selection;
}

final serviceLocationOverrideProvider =
    NotifierProvider<ServiceLocationOverride, ServiceLocationSelection?>(
      ServiceLocationOverride.new,
    );

typedef SearchOrigin = ({double latitude, double longitude});

/// Where artisan lists are searched from: the customer's choice, else the
/// device, else the saved profile location, else the device's default area.
final searchOriginProvider = FutureProvider<SearchOrigin>((ref) async {
  final chosen = ref.watch(serviceLocationOverrideProvider);
  if (chosen != null) {
    return (latitude: chosen.latitude, longitude: chosen.longitude);
  }

  final device = await ref.watch(locationProvider.future);
  if (device.isUsingFallback) {
    // Read as a value, not a future: a profile that fails to load must not
    // hold up the list.
    final profile = ref.watch(clientProfileProvider).asData?.value;
    final latitude = profile?.locationLatitude;
    final longitude = profile?.locationLongitude;
    if (latitude != null && longitude != null) {
      return (latitude: latitude, longitude: longitude);
    }
  }
  return (latitude: device.latitude, longitude: device.longitude);
});
