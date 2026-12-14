import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workchop/core/models/user.dart';
import 'package:workchop/core/network/dio_client.dart';
import 'package:workchop/core/providers/auth_provider.dart';
import 'package:workchop/core/providers/registration_provider.dart';
import 'package:workchop/core/providers/service_guard_provider.dart';
import 'package:workchop/core/routes/app_router.dart';
import 'package:workchop/core/services/push_token_gateway.dart';
import 'package:workchop/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:workchop/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:workchop/features/auth/presentation/pages/profile_picture_page.dart';
import 'package:workchop/features/main_navigation/presentation/pages/main_navigation_page.dart';
import 'package:workchop/features/onboarding/presentation/pages/user_type_selection_page.dart';
import 'package:workchop/features/verification/presentation/pages/verification_offer_page.dart';

import '../../helpers/fake_http_adapter.dart';

class _NoPush implements PushTokenGateway {
  @override
  Future<void> sync() async {}

  @override
  Future<void> unregister() async {}
}

/// A signed-in Google account on the last sign-up step: services are saved and
/// the app is about to push the profile step.
Future<void> _pushProfileStep(
  WidgetTester tester, {
  required UserType userType,
  String? draftUserId = 'user-1',
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  final user = User(
    id: 'user-1',
    fullName: 'Test User',
    email: 'test@example.invalid',
    phoneNumber: '+2340000000000',
    role: userType == UserType.artisan ? UserRole.artisan : UserRole.client,
    userType: userType.name,
  );
  FlutterSecureStorage.setMockInitialValues({
    'auth_token': 'test-token',
    if (draftUserId != null)
      'registration_draft': jsonEncode({
        'userId': draftUserId,
        'userType': userType.name,
        'email': user.email,
        'isOtpVerified': true,
      }),
  });
  SharedPreferences.setMockInitialValues({
    'user_data': jsonEncode(user.toJson()),
  });
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(
        AuthRepositoryImpl(
          AuthRemoteDataSource(
            dio: fakeDio((_) async => jsonResponse(const {})),
          ),
        ),
      ),
      pushTokenGatewayProvider.overrideWithValue(_NoPush()),
    ],
  );
  addTearDown(container.dispose);
  container.read(registrationProvider);
  await container.read(authProvider.future);
  container
      .read(serviceGuardProvider.notifier)
      .setForUser(userId: user.id, hasServices: true);
  final router = container.read(routerProvider);

  tester.view.physicalSize = const Size(1125, 2436);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp.router(routerConfig: router),
      ),
    ),
  );
  // Leave the splash screen and let its delayed navigation expire.
  router.go(AppRoutes.forgotPasswordEmail);
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 4));

  router.push(AppRoutes.profilePicture, extra: userType);
  // Not pumpAndSettle: a bounced user lands on home, which never settles.
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  // The home screen, where a bounced user lands, uses the app's shared client.
  setUpAll(() => DioClient().init());

  for (final userType in [UserType.client, UserType.artisan]) {
    testWidgets('a new Google ${userType.name} reaches the profile step', (
      tester,
    ) async {
      await _pushProfileStep(tester, userType: userType);

      expect(find.byType(ProfilePicturePage), findsOneWidget);
    });
  }

  testWidgets('a new artisan can be shown the verification offer', (
    tester,
  ) async {
    await _pushProfileStep(tester, userType: UserType.artisan);

    final context = tester.element(find.byType(ProfilePicturePage));
    GoRouter.of(context).go(AppRoutes.verificationOffer);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(VerificationOfferPage), findsOneWidget);
  });

  testWidgets('a signed-in account with no sign-up draft is sent home', (
    tester,
  ) async {
    // Home overflows under the test font; its layout is not what this checks.
    final report = FlutterError.onError;
    FlutterError.onError = (details) {
      if (!details.exceptionAsString().contains('overflowed')) {
        report?.call(details);
      }
    };
    try {
      await _pushProfileStep(
        tester,
        userType: UserType.client,
        draftUserId: null,
      );

      expect(find.byType(ProfilePicturePage), findsNothing);
      expect(find.byType(MainNavigationPage), findsOneWidget);
      // Unmount home so none of its timers outlive the test.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 30));
    } finally {
      FlutterError.onError = report;
    }
  });
}
