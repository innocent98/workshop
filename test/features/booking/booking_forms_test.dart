import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/core/providers/location_provider.dart';
import 'package:workchop/features/artisan_profile/domain/models/artisan_public_profile.dart';
import 'package:workchop/features/artisan_profile/presentation/providers/artisan_public_profile_providers.dart';
import 'package:workchop/features/booking/data/booking_remote_datasource.dart';
import 'package:workchop/features/booking/presentation/pages/instant_service_page.dart';
import 'package:workchop/features/booking/presentation/pages/schedule_service_page.dart';
import 'package:workchop/features/bookings/domain/models/artisan_booking.dart';
import 'package:workchop/features/bookings/presentation/providers/artisan_bookings_provider.dart';
import 'package:workchop/features/client_home/domain/models/artisan.dart';
import 'package:workchop/features/client_profile/domain/models/client_profile.dart';
import 'package:workchop/features/client_profile/presentation/providers/client_profile_provider.dart';
import 'package:workchop/features/search/data/models/search_request.dart';
import 'package:workchop/features/search/domain/models/artisan_filters.dart';
import 'package:workchop/features/search/domain/repositories/search_repository.dart';
import 'package:workchop/features/search/presentation/providers/all_artisans_provider.dart';
import 'package:workchop/features/search/presentation/providers/nearby_artisans_provider.dart';
import 'package:workchop/features/search/presentation/providers/search_artisans_by_query_provider.dart';
import 'package:workchop/features/services/presentation/providers/services_provider.dart';

import '../../helpers/fake_http_adapter.dart';

const _artisan = Artisan(
  id: 'artisan-1',
  name: 'Ada Obi',
  service: 'Plumbing',
  imageUrl: '',
  avatarUrl: '',
  serviceId: 7,
  offeredServices: [ArtisanServiceOption(id: 7, name: 'Plumbing')],
);

const _noGps = LocationData(
  latitude: 6.5244,
  longitude: 3.3792,
  permissionGranted: false,
  isUsingFallback: true,
);

class _Location extends LocationNotifier {
  _Location(this.data);
  final LocationData data;

  @override
  Future<LocationData> build() async => data;
}

class _Bookings extends ArtisanBookingsNotifier {
  @override
  Future<List<ArtisanBooking>> build() async => const [];

  @override
  Future<void> refreshSilently() async {}
}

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

class _Searches implements SearchRepository {
  @override
  Future<List<Artisan>> searchArtisans(SearchArtisansRequest request) async {
    _searches.add(request);
    return const [];
  }
}

late List<RequestOptions> _sent;
late List<SearchArtisansRequest> _searches;

Future<void> _pump(
  WidgetTester tester, {
  required ClientProfile profile,
  Widget page = const InstantServicePage(artisan: _artisan),
  bool available = true,
  ResponseBody Function()? reply,
  LocationData device = _noGps,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.physicalSize = const Size(1125, 2436);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  _sent = [];
  _searches = [];
  final dio = fakeDio((options) async {
    _sent.add(options);
    return reply?.call() ?? jsonResponse({'id': 1}, status: 201);
  });
  final router = GoRouter(
    initialLocation: '/form',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('previous screen')),
        routes: [GoRoute(path: 'form', builder: (_, _) => page)],
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        bookingRemoteDataSourceProvider.overrideWithValue(
          BookingRemoteDataSource(dio: dio),
        ),
        clientProfileProvider.overrideWith((ref) async => profile),
        locationProvider.overrideWith(() => _Location(device)),
        artisanBookingsProvider.overrideWith(_Bookings.new),
        searchRepositoryProvider.overrideWithValue(_Searches()),
        servicesProvider.overrideWith((ref) async => const []),
        artisanPublicProfileProvider.overrideWith(
          (ref, id) async => ArtisanPublicProfile(
            id: id,
            fullName: 'Ada Obi',
            averageRating: 0,
            totalRatings: 0,
            totalJobsCompleted: 0,
            isAvailable: available,
          ),
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp.router(routerConfig: router),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String _addressText(WidgetTester tester) => tester
    .widget<TextField>(find.byKey(const Key('job_address_field')))
    .controller!
    .text;

void main() {
  testWidgets('prefills the saved address and sends what was typed', (
    tester,
  ) async {
    await _pump(
      tester,
      profile: _profile(address: '1 Saved Road, Ikeja', lat: 6.6, lng: 3.35),
    );
    expect(_addressText(tester), '1 Saved Road, Ikeja');

    await tester.ensureVisible(find.byKey(const Key('job_address_field')));
    await tester.enterText(
      find.byKey(const Key('job_address_field')),
      '  22 Typed Close, Yaba  ',
    );
    await tester.tap(find.text('Book Artisan'));
    await tester.pumpAndSettle();

    final body = _sent.single.data as Map<String, dynamic>;
    expect(body['job_address'], '22 Typed Close, Yaba');
    expect(body['job_latitude'], 6.6);
    expect(body['job_longitude'], 3.35);
    expect(find.text('previous screen'), findsOneWidget);
  });

  testWidgets('does not prefill coordinates as an address, and requires one', (
    tester,
  ) async {
    await _pump(
      tester,
      profile: _profile(address: '6.60000, 3.35000', lat: 6.6, lng: 3.35),
    );
    expect(_addressText(tester), '');

    await tester.tap(find.text('Book Artisan'));
    await tester.pump();

    expect(find.text('Enter the address for this job'), findsWidgets);
    expect(_sent, isEmpty);
  });

  testWidgets('uses the device position when nothing is saved', (tester) async {
    await _pump(
      tester,
      profile: _profile(address: '1 Saved Road, Ikeja'),
      device: const LocationData(
        latitude: 7.1,
        longitude: 4.2,
        permissionGranted: true,
      ),
    );

    await tester.tap(find.text('Book Artisan'));
    await tester.pumpAndSettle();

    final body = _sent.single.data as Map<String, dynamic>;
    expect(body['job_latitude'], 7.1);
    expect(body['job_longitude'], 4.2);
  });

  for (final (label, typed, latitude) in [
    ('the saved address', '1 Saved Road, Ikeja', 6.6),
    ('another address', '22 Typed Close, Yaba', 7.1),
  ]) {
    testWidgets('pins $label correctly when GPS is on', (tester) async {
      await _pump(
        tester,
        profile: _profile(address: '1 Saved Road, Ikeja', lat: 6.6, lng: 3.35),
        device: const LocationData(
          latitude: 7.1,
          longitude: 4.2,
          permissionGranted: true,
        ),
      );
      await tester.enterText(find.byKey(const Key('job_address_field')), typed);

      await tester.tap(find.text('Book Artisan'));
      await tester.pumpAndSettle();

      final body = _sent.single.data as Map<String, dynamic>;
      expect(body['job_latitude'], latitude);
    });
  }

  testWidgets('with no coordinates at all, says so and sends nothing', (
    tester,
  ) async {
    await _pump(tester, profile: _profile(address: '1 Saved Road, Ikeja'));

    await tester.tap(find.text('Book Artisan'));
    await tester.pump();

    expect(find.textContaining("couldn't find your location"), findsOneWidget);
    expect(_sent, isEmpty);
  });

  testWidgets('shows the refusal when the artisan has gone unavailable', (
    tester,
  ) async {
    const refusal = "This artisan isn't taking new bookings right now.";
    await _pump(
      tester,
      profile: _profile(address: '1 Saved Road, Ikeja', lat: 6.6, lng: 3.35),
      reply: () => jsonResponse({
        'detail': {'code': 'artisan_unavailable', 'message': refusal},
      }, status: 409),
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(InstantServicePage)),
    );
    const filters = ArtisanFilters();
    container.listen(nearbyArtisansProvider, (_, _) {});
    container.listen(allArtisansProvider(filters), (_, _) {});
    container.listen(
      searchArtisansByQueryProvider((query: '', filters: filters)),
      (_, _) {},
    );
    await tester.pumpAndSettle();
    final before = _searches.length;
    expect(before, 3);

    await tester.tap(find.text('Book Artisan'));
    await tester.pumpAndSettle();

    expect(_searches.length, before * 2);
    expect(
      find.descendant(of: find.byType(SnackBar), matching: find.text(refusal)),
      findsOneWidget,
    );
    expect(find.text('previous screen'), findsNothing);
  });

  testWidgets('cannot submit for an unavailable artisan', (tester) async {
    await _pump(
      tester,
      profile: _profile(address: '1 Saved Road, Ikeja', lat: 6.6, lng: 3.35),
      available: false,
    );
    expect(find.textContaining('taking new bookings'), findsOneWidget);

    await tester.tap(find.text('Book Artisan'));
    await tester.pumpAndSettle();

    expect(_sent, isEmpty);
  });

  testWidgets('scheduling asks for the address before the budget', (
    tester,
  ) async {
    await _pump(
      tester,
      profile: _profile(lat: 6.6, lng: 3.35),
      page: const ScheduleServicePage(artisan: _artisan),
    );

    await tester.tap(find.text('Schedule Appointment'));
    await tester.pump();

    expect(find.text('Enter the address for this job'), findsWidgets);
    expect(find.text('Include Budget'), findsNothing);
  });
}
