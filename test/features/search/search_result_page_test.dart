import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/core/providers/location_provider.dart';
import 'package:workchop/core/routes/app_router.dart';
import 'package:workchop/features/client_home/domain/models/artisan.dart';
import 'package:workchop/features/client_profile/presentation/providers/client_profile_provider.dart';
import 'package:workchop/features/search/data/models/search_request.dart';
import 'package:workchop/features/search/domain/repositories/search_repository.dart';
import 'package:workchop/features/search/presentation/providers/nearby_artisans_provider.dart';
import 'package:workchop/features/search_result/presentation/pages/search_result_page.dart';
import 'package:workchop/features/services/presentation/providers/services_provider.dart';

class _Location extends LocationNotifier {
  @override
  Future<LocationData> build() async => const LocationData(
    latitude: 6.5,
    longitude: 3.3,
    permissionGranted: true,
  );
}

/// Finds one artisan until a verified-only filter is applied.
class _Repository implements SearchRepository {
  @override
  Future<List<Artisan>> searchArtisans(SearchArtisansRequest request) async => [
    if (!request.filters.verifiedOnly)
      const Artisan(
        id: 'artisan-1',
        name: 'Ada Obi',
        service: 'Plumbing',
        imageUrl: '',
        avatarUrl: '',
      ),
  ];
}

Future<void> _pump(WidgetTester tester, {required bool scheduleMode}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.physicalSize = const Size(1125, 2436);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) =>
            SearchResultPage(query: '', scheduleMode: scheduleMode),
      ),
      GoRoute(
        path: AppRoutes.scheduleService,
        builder: (_, state) =>
            Scaffold(body: Text('schedule ${(state.extra! as Artisan).name}')),
      ),
      GoRoute(
        path: AppRoutes.artisanProfile,
        builder: (_, _) => const Scaffold(body: Text('artisan profile')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        locationProvider.overrideWith(_Location.new),
        searchRepositoryProvider.overrideWithValue(_Repository()),
        servicesProvider.overrideWith((ref) async => const []),
        clientProfileProvider.overrideWith(
          (ref) async => throw Exception('profile unavailable'),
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

void main() {
  testWidgets('in schedule mode a result opens the scheduling form', (
    tester,
  ) async {
    await _pump(tester, scheduleMode: true);

    await tester.tap(find.text('Ada Obi'));
    await tester.pumpAndSettle();

    expect(find.text('schedule Ada Obi'), findsOneWidget);
  });

  testWidgets('otherwise a result opens the artisan profile', (tester) async {
    await _pump(tester, scheduleMode: false);

    await tester.tap(find.text('Ada Obi'));
    await tester.pumpAndSettle();

    expect(find.text('artisan profile'), findsOneWidget);
  });

  testWidgets('filters that match nobody can be cleared', (tester) async {
    await _pump(tester, scheduleMode: false);

    await tester.tap(find.text('Filter & sort'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verified artisans only'));
    await tester.ensureVisible(find.text('Show results'));
    await tester.tap(find.text('Show results'));
    await tester.pumpAndSettle();
    expect(find.text('No artisans match these filters'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('Ada Obi'), findsOneWidget);
  });
}
