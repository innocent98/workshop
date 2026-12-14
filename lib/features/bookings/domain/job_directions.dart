/// Driving directions to a job, or null when the job has no location at all.
///
/// The typed address wins: the coordinates may only record where the customer
/// was when booking. Older bookings can hold "lat, lng" text as the address,
/// which maps still understand.
Uri? jobDirectionsUri({
  required String address,
  double? latitude,
  double? longitude,
}) {
  var destination = address.trim();
  if (destination.isEmpty) {
    if (latitude == null || longitude == null) return null;
    destination = '$latitude,$longitude';
  }
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': destination,
    'travelmode': 'driving',
  });
}
