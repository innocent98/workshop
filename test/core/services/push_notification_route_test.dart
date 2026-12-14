import 'package:flutter_test/flutter_test.dart';
import 'package:workchop/core/routes/app_router.dart';
import 'package:workchop/core/services/push_notification_service.dart';

void main() {
  for (final event in ['payment_confirmed', 'review_request']) {
    test("tapping a customer's $event push opens the customer home", () {
      expect(
        PushNotificationService.routeForData({'event': event}),
        AppRoutes.clientHome,
      );
    });
  }

  test('tapping a review request opens the rating screen for that job', () {
    expect(
      PushNotificationService.routeForData({
        'event': 'review_request',
        'booking_id': '42',
      }),
      '${AppRoutes.rateBooking}?booking_id=42',
    );
  });

  test('a review request with a broken booking id falls back to home', () {
    expect(
      PushNotificationService.routeForData({
        'event': 'review_request',
        'booking_id': '42&x=1',
      }),
      AppRoutes.clientHome,
    );
  });

  test("tapping an artisan's new review push opens their reviews", () {
    expect(
      PushNotificationService.routeForData({'event': 'review_received'}),
      AppRoutes.myReviews,
    );
  });

  test("the artisan's payment push still opens their jobs", () {
    expect(
      PushNotificationService.routeForData({'event': 'payment_success'}),
      '${AppRoutes.artisanHome}?tab=jobs',
    );
  });
}
