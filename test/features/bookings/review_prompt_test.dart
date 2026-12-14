import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workchop/core/network/dio_client.dart';
import 'package:workchop/core/routes/app_router.dart';
import 'package:workchop/features/bookings/data/datasources/artisan_bookings_remote_datasource.dart';
import 'package:workchop/features/bookings/data/datasources/review_remote_datasource.dart';
import 'package:workchop/features/bookings/data/repositories/artisan_bookings_repository_impl.dart';
import 'package:workchop/features/bookings/presentation/pages/bookings_page.dart';
import 'package:workchop/features/bookings/presentation/pages/rate_booking_page.dart';
import 'package:workchop/features/bookings/presentation/providers/artisan_bookings_provider.dart';
import 'package:workchop/features/bookings/presentation/providers/review_submission_provider.dart';
import 'package:workchop/features/bookings/presentation/widgets/review_dialog.dart';

import '../../helpers/booking_fixtures.dart';
import '../../helpers/fake_http_adapter.dart';

const _confirmedAt = '2030-05-01T13:00:00Z';

Map<String, dynamic> _job({bool confirmed = true, bool reviewed = false}) => {
  ...bookingJson(confirmedAt: confirmed ? _confirmedAt : null),
  'has_review': reviewed,
};

Map<String, dynamic> _list(Map<String, dynamic> booking) => {
  'bookings': [booking],
  'total': 1,
  'page': 1,
  'page_size': 100,
};

/// Pumps [page] against a fake server holding one booking.
Future<List<RequestOptions>> _pump(
  WidgetTester tester,
  Widget page,
  FakeHandler handler, {
  GoRouter? router,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(1125, 2436);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final requests = <RequestOptions>[];
  final dio = fakeDio((o) {
    requests.add(o);
    return handler(o);
  });
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        artisanBookingsRepositoryProvider.overrideWithValue(
          ArtisanBookingsRepositoryImpl(
            remoteDataSource: ArtisanBookingsRemoteDataSource(dio: dio),
          ),
        ),
        reviewRemoteDataSourceProvider.overrideWithValue(
          ReviewRemoteDataSource(dio: dio),
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => router == null
            ? MaterialApp(home: page)
            : MaterialApp.router(routerConfig: router),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return requests;
}

Future<void> _openHistory(WidgetTester tester) async {
  await tester.tap(find.text('History'));
  await tester.pumpAndSettle();
}

Iterable<RequestOptions> _reviewPosts(List<RequestOptions> requests) =>
    requests.where((o) => o.method == 'POST' && o.path == '/reviews');

void main() {
  // BookingsPage builds its payment data source on creation.
  setUpAll(() => DioClient().init());

  Future<ResponseBody> unconfirmedJob(RequestOptions o) async {
    if (o.path == '/reviews') return jsonResponse({'id': 1}, status: 201);
    if (o.method == 'PATCH') return jsonResponse(_job());
    return jsonResponse(_list(_job(confirmed: false)));
  }

  testWidgets('confirming a job asks for a rating, once, and can be skipped', (
    tester,
  ) async {
    final requests = await _pump(tester, const BookingsPage(), unconfirmedJob);
    await _openHistory(tester);

    await tester.tap(find.text('Confirm Job Completion'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewDialog), findsOneWidget);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    expect(find.byType(ReviewDialog), findsNothing);
    expect(find.text('Confirm Job Completion'), findsNothing);
    expect(find.text('Rate Artisan'), findsOneWidget);
    expect(_reviewPosts(requests), isEmpty);
  });

  testWidgets('a rating sent from the prompt marks the job reviewed', (
    tester,
  ) async {
    final requests = await _pump(tester, const BookingsPage(), unconfirmedJob);
    await _openHistory(tester);

    await tester.tap(find.text('Confirm Job Completion'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Submit Review'));
    await tester.tap(find.text('Submit Review'));
    await tester.pumpAndSettle();

    expect(_reviewPosts(requests), hasLength(1));
    expect(find.text('Reviewed'), findsOneWidget);
    expect(find.text('Review submitted'), findsOneWidget);
  });

  testWidgets('a job reviewed earlier still reads Reviewed after a restart', (
    tester,
  ) async {
    await _pump(
      tester,
      const BookingsPage(),
      (o) async => jsonResponse(_list(_job(reviewed: true))),
    );
    await _openHistory(tester);

    expect(find.text('Reviewed'), findsOneWidget);
    expect(find.text('Rate Artisan'), findsNothing);
  });

  testWidgets('a duplicate refused by the server is shown as reviewed', (
    tester,
  ) async {
    await _pump(tester, const BookingsPage(), (o) async {
      if (o.path == '/reviews') {
        return jsonResponse({
          'detail': 'Review already exists for this booking',
        }, status: 400);
      }
      return jsonResponse(_list(_job()));
    });
    await _openHistory(tester);

    await tester.tap(find.text('Rate Artisan'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Submit Review'));
    await tester.tap(find.text('Submit Review'));
    await tester.pumpAndSettle();

    expect(find.text('Reviewed'), findsOneWidget);
    expect(find.text('Review was already submitted'), findsOneWidget);
  });

  group('opened from the review push', () {
    testWidgets('opens the rating form and sends the rating', (tester) async {
      final requests = await _pump(
        tester,
        const RateBookingPage(bookingId: 42),
        (o) async {
          if (o.path == '/reviews') {
            return jsonResponse({'id': 1}, status: 201);
          }
          return jsonResponse(_job());
        },
      );

      expect(find.byType(ReviewDialog), findsOneWidget);
      await tester.ensureVisible(find.text('Submit Review'));
      await tester.tap(find.text('Submit Review'));
      await tester.pumpAndSettle();

      expect(_reviewPosts(requests), hasLength(1));
      expect(find.text("You've rated this job"), findsOneWidget);
    });

    testWidgets('a push for another job prompts for that job', (tester) async {
      final router = GoRouter(
        initialLocation: '${AppRoutes.rateBooking}?booking_id=42',
        routes: [rateBookingRoute],
      );
      await _pump(
        tester,
        const SizedBox.shrink(),
        (o) async => jsonResponse(_job()),
        router: router,
      );
      await tester.tap(
        find.descendant(
          of: find.byType(ReviewDialog),
          matching: find.text('Not now'),
        ),
      );
      await tester.pumpAndSettle();

      router.go('${AppRoutes.rateBooking}?booking_id=43');
      await tester.pumpAndSettle();

      expect(find.byType(ReviewDialog), findsOneWidget);
    });

    testWidgets('a push while the form is open replaces the form', (
      tester,
    ) async {
      final sent = <RequestOptions>[];
      final router = GoRouter(
        initialLocation: '${AppRoutes.rateBooking}?booking_id=42',
        routes: [rateBookingRoute],
      );
      await _pump(tester, const SizedBox.shrink(), (o) async {
        sent.add(o);
        return jsonResponse(_job());
      }, router: router);

      router.go('${AppRoutes.rateBooking}?booking_id=43');
      await tester.pumpAndSettle();

      expect(find.byType(ReviewDialog), findsOneWidget);
      expect(sent.where((o) => o.method == 'POST'), isEmpty);
    });

    testWidgets('can be dismissed and does not reopen by itself', (
      tester,
    ) async {
      await _pump(
        tester,
        const RateBookingPage(bookingId: 42),
        (o) async => jsonResponse(_job()),
      );

      await tester.tap(
        find.descendant(
          of: find.byType(ReviewDialog),
          matching: find.text('Not now'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ReviewDialog), findsNothing);
      expect(find.text('Rate Artisan'), findsOneWidget);
    });

    testWidgets('does not ask again once rated', (tester) async {
      await _pump(
        tester,
        const RateBookingPage(bookingId: 42),
        (o) async => jsonResponse(_job(reviewed: true)),
      );

      expect(find.byType(ReviewDialog), findsNothing);
      expect(find.text("You've rated this job"), findsOneWidget);
    });

    testWidgets('explains a job that is not confirmed yet', (tester) async {
      await _pump(
        tester,
        const RateBookingPage(bookingId: 42),
        (o) async => jsonResponse(_job(confirmed: false)),
      );

      expect(find.byType(ReviewDialog), findsNothing);
      expect(find.text("This job can't be rated yet"), findsOneWidget);
    });

    testWidgets('offers a retry when the job cannot be loaded', (tester) async {
      await _pump(
        tester,
        const RateBookingPage(bookingId: 42),
        (o) async => jsonResponse({'detail': 'boom'}, status: 500),
      );

      expect(find.text("We couldn't load this job"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });
}
