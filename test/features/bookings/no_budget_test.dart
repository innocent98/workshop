import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/core/utils/money_format.dart';
import 'package:workchop/features/bookings/data/datasources/artisan_bookings_remote_datasource.dart';
import 'package:workchop/features/bookings/data/models/artisan_booking_response_model.dart';
import 'package:workchop/features/bookings/data/repositories/artisan_bookings_repository_impl.dart';
import 'package:workchop/features/bookings/domain/models/artisan_booking.dart';
import 'package:workchop/features/bookings/presentation/pages/artisan_jobs_page.dart';
import 'package:workchop/features/bookings/presentation/providers/artisan_bookings_provider.dart';

import '../../helpers/booking_fixtures.dart';
import '../../helpers/fake_http_adapter.dart';

/// What "Ignore Budget" leaves behind: a 0 - 0 range and nothing agreed.
Map<String, dynamic> _noBudget({
  String negotiation = 'none',
  num? offer,
  String min = '0.00',
  String max = '0.00',
}) => {
  ...bookingJson(id: 1, status: 'pending'),
  'budget_min': min,
  'budget_max': max,
  'agreed_amount': null,
  'negotiation_status': negotiation,
  'negotiated_amount': offer,
};

ArtisanBooking _booking(Map<String, dynamic> json) =>
    ArtisanBookingResponseModel.fromJson(json).toDomain();

void main() {
  test('accept step follows what the backend will take', () {
    expect(_booking(_noBudget()).acceptStep, AcceptStep.negotiate);
    expect(
      _booking(_noBudget(negotiation: 'pending_client', offer: 9)).acceptStep,
      AcceptStep.awaitClient,
    );
    expect(
      _booking(_noBudget(negotiation: 'pending_artisan', offer: 9)).acceptStep,
      AcceptStep.useOffer,
    );
    expect(
      _booking(_noBudget(negotiation: 'agreed', offer: 9)).acceptStep,
      AcceptStep.useOffer,
    );
    expect(
      _booking(_noBudget(min: '5000', max: '8000')).acceptStep,
      AcceptStep.askAmount,
    );
  });

  test('a 0 - 0 range reads as no budget', () {
    expect(formatBudget(0, 0), 'No budget given');
    expect(formatBudget(0, 8000), '₦0 - ₦8,000');
  });

  testWidgets('accepting a job with no budget opens price negotiation', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final requests = <RequestOptions>[];
    final dio = fakeDio((o) async {
      requests.add(o);
      if (o.method == 'GET') {
        return jsonResponse({
          'bookings': [_noBudget()],
          'total': 1,
          'page': 1,
          'page_size': 100,
        });
      }
      return jsonResponse(
        _noBudget(negotiation: 'pending_client', offer: 7500),
      );
    });
    tester.view.physicalSize = const Size(1125, 2436);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          artisanBookingsRepositoryProvider.overrideWithValue(
            ArtisanBookingsRepositoryImpl(
              remoteDataSource: ArtisanBookingsRemoteDataSource(dio: dio),
            ),
          ),
        ],
        child: ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, _) => const MaterialApp(home: ArtisanJobsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('₦0'), findsNothing);

    await tester.ensureVisible(find.text('Accept'));
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();

    expect(find.text('Negotiate Price'), findsOneWidget);
    expect(find.textContaining('gave no budget'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '7500');
    await tester.enterText(find.byType(TextField).last, 'Materials included');
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();

    final sent = requests.singleWhere((r) => r.method == 'PATCH');
    expect(sent.path, '/bookings/1/negotiate');
    expect((sent.data as Map)['negotiated_amount'], 7500);
  });
}
