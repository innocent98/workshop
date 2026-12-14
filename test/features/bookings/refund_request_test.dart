import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workchop/core/network/dio_client.dart';
import 'package:workchop/features/artisan_home/presentation/pages/job_detail_page.dart';
import 'package:workchop/features/bookings/data/datasources/artisan_bookings_remote_datasource.dart';
import 'package:workchop/features/bookings/data/models/artisan_booking_response_model.dart';
import 'package:workchop/features/bookings/data/repositories/artisan_bookings_repository_impl.dart';
import 'package:workchop/features/bookings/domain/models/artisan_booking.dart';
import 'package:workchop/features/bookings/presentation/pages/artisan_jobs_page.dart';
import 'package:workchop/features/bookings/presentation/pages/bookings_page.dart';
import 'package:workchop/features/bookings/presentation/providers/artisan_bookings_provider.dart';

import '../../helpers/booking_fixtures.dart';
import '../../helpers/fake_http_adapter.dart';

const _reason = 'The artisan never turned up';

Map<String, dynamic> _underReview({String type = 'refund_request'}) => {
  ...bookingJson(
    status: 'disputed',
    disputedAt: '2030-05-01T12:00:00Z',
    disputeReason: _reason,
  ),
  'dispute_type': type,
};

ArtisanBooking _booking(Map<String, dynamic> json) =>
    ArtisanBookingResponseModel.fromJson(json).toDomain();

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
  FakeHandler handler,
) async {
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
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(home: page),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return requests;
}

Future<void> _sendRequest(WidgetTester tester, String reason) async {
  await tester.ensureVisible(find.text('Request refund'));
  await tester.tap(find.text('Request refund'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), reason);
  await tester.tap(find.text('Send request'));
  await tester.pumpAndSettle();
}

void main() {
  // BookingsPage builds its payment and review data sources on creation.
  setUpAll(() => DioClient().init());

  test('a refund can be requested only while paid or in progress', () {
    for (final status in ['paid', 'in_progress']) {
      expect(_booking(bookingJson(status: status)).canRequestRefund, isTrue);
    }
    for (final status in [
      'pending',
      'accepted',
      'completed',
      'cancelled',
      'rejected',
      'disputed',
    ]) {
      expect(
        _booking(bookingJson(status: status)).canRequestRefund,
        isFalse,
        reason: status,
      );
    }
  });

  test('under review means a disputed refund request, nothing else', () {
    expect(_booking(_underReview()).isRefundUnderReview, isTrue);
    expect(
      _booking(_underReview(type: 'completion_dispute')).isRefundUnderReview,
      isFalse,
    );
    // A refunded booking keeps the type but is no longer under review.
    expect(
      _booking({..._underReview(), 'status': 'cancelled'}).isRefundUnderReview,
      isFalse,
    );
    // An open request stays in the artisan's upcoming jobs.
    expect(_booking(_underReview()).isUpcoming, isTrue);
    expect(
      _booking(_underReview(type: 'completion_dispute')).isUpcoming,
      isFalse,
    );
  });

  testWidgets('customer sends a request and sees it under review', (
    tester,
  ) async {
    final requests = await _pump(tester, const BookingsPage(), (o) async {
      if (o.method == 'GET') {
        return jsonResponse(_list(bookingJson(status: 'paid')));
      }
      return jsonResponse(_underReview());
    });

    await tester.ensureVisible(find.text('Request refund'));
    await tester.tap(find.text('Request refund'));
    await tester.pumpAndSettle();
    expect(find.textContaining('not guaranteed'), findsOneWidget);
    expect(find.textContaining('cannot withdraw'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'late');
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(requests.where((r) => r.method == 'PATCH'), isEmpty);

    await tester.enterText(find.byType(TextField), '  $_reason  ');
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();

    final sent = requests.singleWhere((r) => r.method == 'PATCH');
    expect(sent.path, '/bookings/42/request-refund');
    expect(sent.data, {'reason': _reason});
    expect(find.text('Refund under review'), findsOneWidget);
    expect(find.text('Request refund'), findsNothing);
  });

  testWidgets('a refused request shows the server message', (tester) async {
    await _pump(tester, const BookingsPage(), (o) async {
      if (o.method == 'GET') {
        return jsonResponse(_list(bookingJson(status: 'in_progress')));
      }
      return jsonResponse({
        'detail': {
          'code': 'refund_not_available',
          'message': 'A refund cannot be requested now.',
        },
      }, status: 409);
    });

    await _sendRequest(tester, _reason);

    expect(find.text('A refund cannot be requested now.'), findsOneWidget);
  });

  testWidgets('a lost connection does not claim the request failed', (
    tester,
  ) async {
    final requests = await _pump(tester, const BookingsPage(), (o) async {
      if (o.method == 'GET') {
        return jsonResponse(_list(bookingJson(status: 'paid')));
      }
      return connectionError(o);
    });

    await _sendRequest(tester, _reason);

    expect(
      find.textContaining("couldn't confirm your refund request"),
      findsOneWidget,
    );
    // The booking is re-read, in case the request did arrive.
    expect(requests.where((r) => r.method == 'GET'), hasLength(2));
  });

  testWidgets('a completion dispute keeps its own wording', (tester) async {
    await _pump(
      tester,
      const BookingsPage(),
      (o) async =>
          jsonResponse(_list(_underReview(type: 'completion_dispute'))),
    );

    expect(find.text('Disputed'), findsOneWidget);
    expect(find.text('Refund under review'), findsNothing);
    expect(find.text('Request refund'), findsNothing);
  });

  testWidgets('artisan jobs list shows the request and no start action', (
    tester,
  ) async {
    await _pump(
      tester,
      const ArtisanJobsPage(),
      (o) async => jsonResponse(_list(_underReview())),
    );

    expect(find.text('Refund under review'), findsOneWidget);
    expect(find.text('Start Job'), findsNothing);
    expect(find.text('Continue Job'), findsNothing);
    expect(find.text('Directions'), findsNothing);
  });

  testWidgets('artisan job detail says to stop and offers no actions', (
    tester,
  ) async {
    await _pump(
      tester,
      JobDetailPage(job: _booking(_underReview())),
      (o) async => jsonResponse(_underReview()),
    );

    await tester.scrollUntilVisible(
      find.byKey(const Key('refund_review_notice')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining("Don't start or continue"), findsOneWidget);
    expect(find.textContaining(_reason), findsOneWidget);
    for (final action in [
      'Start Job',
      'Complete Job',
      'Log Progress',
      'Done',
    ]) {
      expect(find.text(action), findsNothing, reason: action);
    }
  });
}
