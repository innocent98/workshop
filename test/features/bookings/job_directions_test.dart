import 'package:flutter_test/flutter_test.dart';
import 'package:workchop/features/bookings/domain/job_directions.dart';

String? _destination({String address = '', double? lat, double? lng}) =>
    jobDirectionsUri(
      address: address,
      latitude: lat,
      longitude: lng,
    )?.queryParameters['destination'];

void main() {
  test('the typed address wins over the coordinates', () {
    expect(
      _destination(address: '  22 Typed Close, Yaba ', lat: 6.6, lng: 3.35),
      '22 Typed Close, Yaba',
    );
  });

  test('coordinates are used only when there is no address', () {
    expect(_destination(address: '   ', lat: 6.6, lng: 3.35), '6.6,3.35');
  });

  test('an old booking with coordinate text still works', () {
    expect(_destination(address: '6.52440, 3.37920'), '6.52440, 3.37920');
  });

  test('a job with neither has no directions', () {
    expect(_destination(), isNull);
    expect(_destination(lat: 6.6), isNull);
  });
}
