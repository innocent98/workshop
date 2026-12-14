import '../../../core/providers/location_provider.dart';
import '../../client_profile/domain/models/client_profile.dart';
import '../../search/domain/models/service_location.dart';

typedef JobCoordinates = ({double latitude, double longitude});

/// Where the job is pinned on the map, or null when nothing real is known.
/// The device's default area is not a location and is never sent.
JobCoordinates? resolveJobCoordinates({
  ServiceLocationSelection? chosen,
  ClientProfile? profile,
  LocationData? device,
}) {
  if (chosen != null) {
    return (latitude: chosen.latitude, longitude: chosen.longitude);
  }
  final latitude = profile?.locationLatitude;
  final longitude = profile?.locationLongitude;
  if (latitude != null && longitude != null) {
    return (latitude: latitude, longitude: longitude);
  }
  if (device != null && !device.isUsingFallback) {
    return (latitude: device.latitude, longitude: device.longitude);
  }
  return null;
}

/// Why [address] cannot be sent, or null when it can. Mirrors the API's limits.
String? jobAddressError(String address) {
  final text = address.trim();
  if (text.isEmpty) return 'Enter the address for this job';
  if (text.length < 5) return 'Add more detail to the address';
  return null;
}
