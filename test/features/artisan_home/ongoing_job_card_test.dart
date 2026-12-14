import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/features/artisan_home/presentation/widgets/ongoing_job_card.dart';
import 'package:workchop/features/bookings/data/models/artisan_booking_response_model.dart';

import '../../helpers/booking_fixtures.dart';

Future<void> _pump(WidgetTester tester, String status) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.physicalSize = const Size(1125, 2436);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, _) => MaterialApp(
        home: Scaffold(
          body: OngoingJobCard(
            booking: ArtisanBookingResponseModel.fromJson(
              bookingJson(status: status),
            ).toDomain(),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('accepted and unpaid is not called ongoing', (tester) async {
    await _pump(tester, 'accepted');

    expect(find.text('ACCEPTED'), findsOneWidget);
    expect(find.text('Awaiting payment'), findsOneWidget);
    expect(find.text('ONGOING JOB'), findsNothing);
    expect(find.text('In progress'), findsNothing);
    expect(find.text('Continue Job'), findsNothing);
  });

  testWidgets('paid is ready to start', (tester) async {
    await _pump(tester, 'paid');

    expect(find.text('PAID JOB'), findsOneWidget);
    expect(find.text('Ready to start'), findsOneWidget);
  });

  testWidgets('started work is the ongoing job', (tester) async {
    await _pump(tester, 'in_progress');

    expect(find.text('ONGOING JOB'), findsOneWidget);
    expect(find.text('In progress'), findsOneWidget);
    expect(find.text('Continue Job'), findsOneWidget);
  });
}
