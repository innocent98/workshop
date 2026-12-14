final RegExp _coordinatePair = RegExp(
  r'^\s*-?\d+(\.\d+)?\s*,\s*-?\d+(\.\d+)?\s*$',
);

/// A saved address a person would recognise. Empty for a missing value or a
/// bare "lat, lng" pair, which the location sync stores when it cannot name
/// the place.
String usableAddress(String? address) {
  final text = address?.trim() ?? '';
  return _coordinatePair.hasMatch(text) ? '' : text;
}
