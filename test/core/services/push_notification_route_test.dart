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

  test("the artisan's payment push still opens their jobs", () {
    expect(
      PushNotificationService.routeForData({'event': 'payment_success'}),
      '${AppRoutes.artisanHome}?tab=jobs',
    );
  });
}
