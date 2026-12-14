import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/core/providers/location_provider.dart';
import 'package:workchop/features/client_home/domain/models/artisan.dart';
import 'package:workchop/features/search/data/models/search_request.dart';
import 'package:workchop/features/search/domain/models/artisan_filters.dart';
import 'package:workchop/features/search/domain/models/service_location.dart';
import 'package:workchop/features/search/domain/repositories/search_repository.dart';
import 'package:workchop/features/search/presentation/providers/all_artisans_provider.dart';
import 'package:workchop/features/search/presentation/providers/nearby_artisans_provider.dart';
import 'package:workchop/features/search/presentation/providers/service_location_provider.dart';
import 'package:workchop/features/search/presentation/widgets/artisan_filter_bar.dart';

class _Location extends LocationNotifier {
  @override
  Future<LocationData> build() async => const LocationData(
    latitude: 6.5,
    longitude: 3.3,
    permissionGranted: true,
  );
}

class _Repository implements SearchRepository {
  final List<SearchArtisansRequest> requests = [];

  @override
  Future<List<Artisan>> searchArtisans(SearchArtisansRequest request) async {
    requests.add(request);
    return const [];
  }
}

void main() {
  test('sends only the filters that are set', () {
    final params = const SearchArtisansRequest(
      latitude: 6.5,
      longitude: 3.3,
    ).toQueryParameters();

    expect(params['sort_by'], 'distance');
    expect(params['verified_only'], false);
    expect(params.keys, isNot(contains('min_rating')));
    expect(params.keys, isNot(contains('min_hourly_rate')));
  });

  test('sends filters and sort under the API names', () {
    final params = const SearchArtisansRequest(
      latitude: 6.5,
      longitude: 3.3,
      pageSize: 100,
      filters: ArtisanFilters(
        sort: ArtisanSort.topRated,
        verifiedOnly: true,
        minRating: 4,
        minPrice: 1000,
        maxPrice: 5000,
      ),
    ).toQueryParameters();

    expect(params, containsPair('sort_by', 'rating'));
    expect(params, containsPair('sort_order', 'desc'));
    expect(params, containsPair('verified_only', true));
    expect(params, containsPair('min_rating', 4));
    expect(params, containsPair('min_hourly_rate', 1000));
    expect(params, containsPair('max_hourly_rate', 5000));
    expect(params, containsPair('page_size', 100));
  });

  test('a chosen location moves the home and all-artisans lists', () async {
    final repository = _Repository();
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        locationProvider.overrideWith(_Location.new),
        searchRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    container.listen(nearbyArtisansProvider, (_, _) {});
    container.listen(allArtisansProvider(const ArtisanFilters()), (_, _) {});

    await container.read(nearbyArtisansProvider.future);
    await container.read(allArtisansProvider(const ArtisanFilters()).future);
    expect(repository.requests.map((r) => r.latitude), everyElement(6.5));

    repository.requests.clear();
    container
        .read(serviceLocationOverrideProvider.notifier)
        .choose(
          const ServiceLocationSelection(
            latitude: 9,
            longitude: 7,
            address: 'Abuja',
          ),
        );
    await container.read(nearbyArtisansProvider.future);
    await container.read(allArtisansProvider(const ArtisanFilters()).future);

    expect(repository.requests, hasLength(2));
    expect(repository.requests.map((r) => r.latitude), everyElement(9));
  });

  testWidgets('the sheet returns the chosen filters and rejects max < min', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(1125, 2436);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    ArtisanFilters? chosen;

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: ArtisanFilterBar(
              filters: const ArtisanFilters(),
              onChanged: (value) => chosen = value,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Filter & sort'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Top rated'));
    await tester.tap(find.text('Verified artisans only'));
    await tester.tap(find.text('4+'));
    await tester.enterText(find.byKey(const Key('filter_min_price')), '5000');
    await tester.enterText(find.byKey(const Key('filter_max_price')), '1000');
    await tester.ensureVisible(find.text('Show results'));
    await tester.tap(find.text('Show results'));
    await tester.pumpAndSettle();
    expect(find.text('Maximum must not be below minimum'), findsOneWidget);
    expect(chosen, isNull);

    await tester.enterText(find.byKey(const Key('filter_max_price')), '9000');
    await tester.ensureVisible(find.text('Show results'));
    await tester.tap(find.text('Show results'));
    await tester.pumpAndSettle();

    expect(
      chosen,
      const ArtisanFilters(
        sort: ArtisanSort.topRated,
        verifiedOnly: true,
        minRating: 4,
        minPrice: 5000,
        maxPrice: 9000,
      ),
    );
  });
}
