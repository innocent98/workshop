import 'package:flutter_test/flutter_test.dart';
import 'package:workchop/features/bookings/data/models/artisan_booking_response_model.dart';

import '../../helpers/booking_fixtures.dart';

void main() {
  test('the job date is in device time, not UTC', () {
    final booking = ArtisanBookingResponseModel.fromJson(
      bookingJson(),
    ).toDomain();

    // Screens format the fields directly, so a UTC value shows the wrong hour.
    expect(booking.jobDate.isUtc, isFalse);
    expect(
      booking.jobDate.isAtSameMomentAs(DateTime.utc(2030, 5, 1, 10)),
      isTrue,
    );
  });
}
