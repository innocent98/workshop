import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workchop/core/providers/location_provider.dart';
import 'package:workchop/core/routes/app_router.dart';
import 'package:workchop/features/artisan_profile/presentation/providers/report_review_provider.dart';
import 'package:workchop/features/booking/data/booking_preferences_store.dart';
import 'package:workchop/features/booking/data/booking_remote_datasource.dart';
import 'package:workchop/features/booking/domain/booking_preferences.dart';
import 'package:workchop/features/booking/presentation/pages/booking_preferences_page.dart';
import 'package:workchop/features/booking/presentation/pages/instant_service_page.dart';
import 'package:workchop/features/booking/presentation/pages/schedule_service_page.dart';
import 'package:workchop/features/client_home/domain/models/artisan.dart';
import 'package:workchop/features/client_profile/domain/models/client_profile.dart';
import 'package:workchop/features/client_profile/presentation/providers/client_profile_provider.dart';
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

class _Location extends LocationNotifier {
  @override
  Future<LocationData> build() async => const LocationData(
    latitude: 6.5244,
    longitude: 3.3792,
    permissionGranted: false,
    isUsingFallback: true,
  );
}

final _sent = <RequestOptions>[];

Future<void> _pump(
  WidgetTester tester,
  Widget page, {
  Map<String, Object> stored = const {},
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  SharedPreferences.setMockInitialValues(stored);
  tester.view
    ..physicalSize = const Size(1125, 2436)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  _sent.clear();
  final router = GoRouter(
    initialLocation: '/page',
    routes: [
      GoRoute(path: '/page', builder: (_, _) => page),
      GoRoute(
        path: AppRoutes.clientHome,
        builder: (_, _) => const Scaffold(body: Text('client home')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        currentUserIdProvider.overrideWithValue('client-1'),
        bookingRemoteDataSourceProvider.overrideWithValue(
          BookingRemoteDataSource(
            dio: fakeDio((o) async {
              _sent.add(o);
              return jsonResponse({'id': 1}, status: 201);
            }),
          ),
        ),
        clientProfileProvider.overrideWith(
          (ref) async => ClientProfile(
            id: 'client-1',
            fullName: 'Test Client',
            email: 'client@example.test',
            phoneNumber: '+2348000000000',
            locationAddress: '1 Test Road, Ikeja',
            locationLatitude: 6.6,
            locationLongitude: 3.35,
            isEmailVerified: true,
            isActive: true,
            createdAt: DateTime(2030),
          ),
        ),
        locationProvider.overrideWith(_Location.new),
        servicesProvider.overrideWith((ref) async => const []),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp.router(routerConfig: router),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<BookingPreferences?> _saved() =>
    BookingPreferencesStore().load('client-1');

Map<String, Object> _stored(String json) => {
  'booking_preferences_client-1': json,
};

Finder _field(String label) => find.widgetWithText(TextField, label);

List<String> _amounts(WidgetTester tester) => tester
    .widgetList<TextField>(find.byType(TextField))
    .map((f) => f.controller?.text ?? '')
    .toList();

void main() {
  group('the sign-up step', () {
    testWidgets('can be skipped without saving anything', (tester) async {
      await _pump(tester, const BookingPreferencesPage());

      await tester.tap(find.text('Skip for now'));
      await tester.pumpAndSettle();

      expect(find.text('client home'), findsOneWidget);
      expect(await _saved(), isNull);
    });

    testWidgets('saves the budget and time on this device', (tester) async {
      await _pump(tester, const BookingPreferencesPage());

      await tester.enterText(_field('Minimum'), '10,000');
      await tester.enterText(_field('Maximum'), '20000');
      await tester.tap(find.text('Afternoon'));
      await tester.pump();
      await tester.ensureVisible(find.text('Save and continue'));
      await tester.tap(find.text('Save and continue'));
      await tester.pumpAndSettle();

      expect(find.text('client home'), findsOneWidget);
      final saved = await _saved();
      expect(saved?.budgetMin, 10000);
      expect(saved?.budgetMax, 20000);
      expect(saved?.time, PreferredTime.afternoon);
    });

    for (final (min, max, message) in [
      ('5000', '', 'Enter both amounts, or leave both empty'),
      ('9000', '5000', 'The maximum must be at least the minimum'),
    ]) {
      testWidgets('refuses the budget "$min" to "$max"', (tester) async {
        await _pump(tester, const BookingPreferencesPage());

        await tester.enterText(_field('Minimum'), min);
        await tester.enterText(_field('Maximum'), max);
        await tester.ensureVisible(find.text('Save and continue'));
        await tester.tap(find.text('Save and continue'));
        await tester.pumpAndSettle();

        expect(find.text(message), findsOneWidget);
        expect(find.text('client home'), findsNothing);
      });
    }
  });

  const preferences =
      '{"budget_min":10000,"budget_max":20000,"time":"afternoon"}';

  testWidgets('instant booking starts from the saved budget', (tester) async {
    await _pump(
      tester,
      const InstantServicePage(artisan: _artisan),
      stored: _stored(preferences),
    );

    expect(_amounts(tester), containsAll(['10,000', '20,000']));
    expect(find.text('Your usual range, edit for this job'), findsOneWidget);
  });

  testWidgets('instant booking keeps its default with nothing saved', (
    tester,
  ) async {
    await _pump(tester, const InstantServicePage(artisan: _artisan));

    expect(_amounts(tester), containsAll(['25,000', '35,000']));
  });

  testWidgets('another account does not get these preferences', (tester) async {
    await _pump(
      tester,
      const InstantServicePage(artisan: _artisan),
      stored: {'booking_preferences_someone-else': preferences},
    );

    expect(_amounts(tester), containsAll(['25,000', '35,000']));
  });

  testWidgets('scheduling starts from the saved time and budget', (
    tester,
  ) async {
    await _pump(
      tester,
      const ScheduleServicePage(artisan: _artisan),
      stored: _stored(preferences),
    );

    // Next month, so the preferred time is never already past.
    await tester.ensureVisible(find.byIcon(Icons.chevron_right));
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Schedule Appointment'));
    await tester.tap(find.text('Schedule Appointment'));
    await tester.pumpAndSettle();

    expect(_amounts(tester), containsAll(['10,000', '20,000']));
    await tester.tap(find.text('Include Budget'));
    await tester.pumpAndSettle();

    final body = _sent.single.data as Map<String, dynamic>;
    expect(DateTime.parse(body['job_date'] as String).toLocal().hour, 13);
    expect(body['budget_min'], 10000);
    expect(body['budget_max'], 20000);
  });
}
