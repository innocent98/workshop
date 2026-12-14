import 'package:flutter_test/flutter_test.dart';
import 'package:workchop/core/providers/location_provider.dart';
import 'package:workchop/core/utils/address_text.dart';
import 'package:workchop/features/booking/domain/job_location.dart';
import 'package:workchop/features/client_profile/domain/models/client_profile.dart';
import 'package:workchop/features/search/domain/models/service_location.dart';

ClientProfile _profile({String? address, double? lat, double? lng}) =>
    ClientProfile(
      id: '1',
      fullName: 'Test Client',
      email: 'client@example.test',
      phoneNumber: '+2348000000000',
      locationAddress: address,
      locationLatitude: lat,
      locationLongitude: lng,
      isEmailVerified: true,
      isActive: true,
      createdAt: DateTime(2030),
    );

const _realDevice = LocationData(
  latitude: 7,
  longitude: 4,
  permissionGranted: true,
);
const _defaultArea = LocationData(
  latitude: 6.5244,
  longitude: 3.3792,
  permissionGranted: false,
  isUsingFallback: true,
);

void main() {
  group('resolveJobCoordinates', () {
    const saved = '1 Saved Road, Ikeja';
    const typed = '22 Typed Close, Yaba';
    const chosen = ServiceLocationSelection(
      latitude: 9,
      longitude: 8,
      address: 'Chosen',
    );
    final profile = _profile(address: saved, lat: 6, lng: 3);

    JobCoordinates? resolve(
      String address, {
      ServiceLocationSelection? chosen,
      ClientProfile? profile,
      LocationData? device,
    }) => resolveJobCoordinates(
      address: address,
      chosen: chosen,
      profile: profile,
      device: device,
    );

    test('a chosen location wins', () {
      expect(
        resolve(saved, chosen: chosen, profile: profile, device: _realDevice),
        (latitude: 9.0, longitude: 8.0),
      );
    });

    test('the saved point goes with the saved address', () {
      expect(resolve('  $saved ', profile: profile, device: _realDevice), (
        latitude: 6.0,
        longitude: 3.0,
      ));
    });

    test('a different address is pinned from the device', () {
      expect(resolve(typed, profile: profile, device: _realDevice), (
        latitude: 7.0,
        longitude: 4.0,
      ));
    });

    test('without a device position the saved point is used', () {
      expect(resolve(typed, profile: profile, device: _defaultArea), (
        latitude: 6.0,
        longitude: 3.0,
      ));
    });

    test('never invents coordinates from the default area', () {
      expect(resolve(typed, profile: _profile(), device: _defaultArea), isNull);
      expect(resolve(typed), isNull);
    });
  });

  test('a bare coordinate pair is not treated as an address', () {
    expect(usableAddress('6.52440, 3.37920'), '');
    expect(usableAddress('-1.5,36'), '');
    expect(usableAddress('  12 Example Street  '), '12 Example Street');
    expect(usableAddress(null), '');
  });

  test('the address is required and at least 5 characters', () {
    expect(jobAddressError('   '), isNotNull);
    expect(jobAddressError('Home'), isNotNull);
    expect(jobAddressError('12 Example Street'), isNull);
  });
}
