/// A place the customer chose to get work done at.
class ServiceLocationSelection {
  final double latitude;
  final double longitude;
  final String address;

  const ServiceLocationSelection({
    required this.latitude,
    required this.longitude,
    required this.address,
  });
}
