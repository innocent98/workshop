import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/features/artisan_profile/domain/models/artisan_profile.dart';
import 'package:workchop/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:workchop/features/profile/presentation/pages/artisan_profile_edit_page.dart';
import 'package:workchop/features/profile/presentation/providers/profile_actions_provider.dart';
import 'package:workchop/features/services/presentation/providers/services_provider.dart';

import '../../helpers/fake_http_adapter.dart';

late List<RequestOptions> _sent;

Future<void> _pump(WidgetTester tester, {double? radius}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.physicalSize = const Size(1125, 2436);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  _sent = [];
  final dio = fakeDio((options) async {
    if (options.method == 'GET') {
      return jsonResponse([
        {'id': 7, 'name': 'Plumbing'},
      ]);
    }
    _sent.add(options);
    return jsonResponse(const {});
  });

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        profileRemoteDataSourceProvider.overrideWithValue(
          ProfileRemoteDataSource(dio: dio),
        ),
        servicesProvider.overrideWith((ref) async => const []),
        serviceCategoriesProvider.overrideWith((ref) async => const []),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          initialRoute: '/edit',
          routes: {
            '/': (_) => const Scaffold(),
            '/edit': (_) => ArtisanProfileEditPage(
              profile: ArtisanProfile(
                id: 'artisan-1',
                fullName: 'Ada Obi',
                availabilityStatus: AvailabilityStatus.available,
                totalJobsCompleted: 0,
                averageRating: 0,
                serviceRadiusKm: radius,
              ),
            ),
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder get _radiusField => find.widgetWithText(TextField, 'Radius (km)');

Future<Map<String, dynamic>> _save(WidgetTester tester) async {
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
  return _sent.firstWhere((r) => r.path == '/profiles/artisans/me').data
      as Map<String, dynamic>;
}

void main() {
  testWidgets('says that an empty radius means no limit', (tester) async {
    await _pump(tester);
    expect(find.text('Empty means no limit'), findsOneWidget);
  });

  for (final radius in <double?>[null, 7.5]) {
    testWidgets('saving without touching a radius of $radius sends none', (
      tester,
    ) async {
      await _pump(tester, radius: radius);

      final body = await _save(tester);

      expect(body.keys, isNot(contains('service_radius_km')));
      expect(body.keys, isNot(contains('service_radius_edited')));
    });
  }

  testWidgets('clearing the field removes the limit', (tester) async {
    await _pump(tester, radius: 25);
    await tester.enterText(_radiusField, '');

    final body = await _save(tester);

    expect(body, containsPair('service_radius_km', null));
    expect(body, containsPair('service_radius_edited', true));
  });

  testWidgets('a typed radius is sent as entered', (tester) async {
    await _pump(tester);
    await tester.enterText(_radiusField, '10');

    final body = await _save(tester);

    expect(body, containsPair('service_radius_km', 10));
    expect(body, containsPair('service_radius_edited', true));
  });

  testWidgets('text that is not a number does not remove the limit', (
    tester,
  ) async {
    await _pump(tester, radius: 25);
    await tester.enterText(_radiusField, '2,5');

    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(
      find.text('Service radius must be between 1 and 100 km'),
      findsOneWidget,
    );
    expect(_sent, isEmpty);
  });
}
