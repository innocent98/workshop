import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workchop/core/network/api_exception.dart';
import 'package:workchop/core/providers/registration_provider.dart';
import 'package:workchop/core/routes/app_router.dart';
import 'package:workchop/core/services/push_token_gateway.dart';
import 'package:workchop/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:workchop/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:workchop/features/auth/presentation/pages/profile_picture_page.dart';
import 'package:workchop/features/onboarding/presentation/pages/user_type_selection_page.dart';

import '../../helpers/fake_http_adapter.dart';

class _NoPush implements PushTokenGateway {
  @override
  Future<void> sync() async {}

  @override
  Future<void> unregister() async {}
}

const _draft = {
  'userId': 'user-1',
  'userType': 'client',
  'email': 'test@example.invalid',
  'password': 'not-a-real-password',
  'isOtpVerified': true,
};

ResponseBody _loginOk() => jsonResponse({
  'token': 'test-token',
  'user': {
    'id': 'user-1',
    'full_name': 'Test User',
    'email': 'test@example.invalid',
    'phone_number': '+2340000000000',
    'user_type': 'client',
  },
});

Future<List<RequestOptions>> _pumpAndSubmit(
  WidgetTester tester, {
  required Future<ResponseBody> Function(RequestOptions) backend,
  String about = '',
  Map<String, Object> draft = _draft,
  UserType userType = UserType.client,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  FlutterSecureStorage.setMockInitialValues({
    'registration_draft': jsonEncode(draft),
  });
  SharedPreferences.setMockInitialValues({});
  final requests = <RequestOptions>[];
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(
        AuthRepositoryImpl(
          AuthRemoteDataSource(
            dio: fakeDio((o) {
              requests.add(o);
              return backend(o);
            }),
          ),
        ),
      ),
      pushTokenGatewayProvider.overrideWithValue(_NoPush()),
    ],
  );
  addTearDown(container.dispose);
  // Earlier sign-up screens have already loaded the draft by now.
  container.read(registrationProvider);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => ProfilePicturePage(userType: userType),
      ),
      GoRoute(
        path: AppRoutes.verificationOffer,
        builder: (_, _) => const Scaffold(body: Text('verification offer')),
      ),
      GoRoute(
        path: AppRoutes.locationGate,
        builder: (_, _) => const Scaffold(body: Text('location gate')),
      ),
    ],
  );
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
  await tester.pumpAndSettle();
  if (about.isNotEmpty) {
    await tester.enterText(find.byType(TextField), about);
    await tester.pump();
  }
  await tester.tap(find.text('Complete Registration'));
  await tester.pumpAndSettle();
  return requests;
}

Map<String, String> _fields(RequestOptions request) =>
    Map.fromEntries((request.data as FormData).fields);

const _stepGone =
    'This registration step is no longer available. '
    'Please sign in to continue.';

void main() {
  testWidgets(
    'without a photo, sign-up is still completed with the About text',
    (tester) async {
      final requests = await _pumpAndSubmit(
        tester,
        about: '  I like tidy homes.  ',
        backend: (o) async => o.path == '/auth/login'
            ? _loginOk()
            : jsonResponse({'message': 'Registration completed successfully'}),
      );

      expect(requests.map((r) => r.path), [
        '/auth/register/profile',
        '/auth/login',
      ]);
      expect(_fields(requests.first), {
        'user_id': 'user-1',
        'bio': 'I like tidy homes.',
      });
      expect((requests.first.data as FormData).files, isEmpty);
      expect(find.text('location gate'), findsOneWidget);
    },
  );

  testWidgets(
    'a retry after a completed sign-up signs in instead of stalling',
    (tester) async {
      final requests = await _pumpAndSubmit(
        tester,
        backend: (o) async => o.path == '/auth/login'
            ? _loginOk()
            : jsonResponse({'detail': _stepGone}, status: 400),
      );

      expect(_fields(requests.first), {'user_id': 'user-1'});
      expect(find.text('location gate'), findsOneWidget);
    },
  );

  testWidgets('a refused profile stays on the page with the backend reason', (
    tester,
  ) async {
    final requests = await _pumpAndSubmit(
      tester,
      backend: (o) async =>
          jsonResponse({'detail': 'Invalid file type'}, status: 400),
    );

    // No sign-in attempt: logins are rate limited and this one cannot work.
    expect(requests.map((r) => r.path), ['/auth/register/profile']);
    expect(find.text('Invalid file type'), findsOneWidget);
    expect(find.text('location gate'), findsNothing);
  });

  testWidgets('when the sign-in after a finished sign-up is rate limited, '
      'that is what shows', (tester) async {
    const limited =
        'Too many login attempts. Please wait a few minutes before '
        'attempting to log in again.';
    await _pumpAndSubmit(
      tester,
      backend: (o) async => o.path == '/auth/login'
          ? jsonResponse({
              'error': 'Rate limit exceeded',
              'message': limited,
            }, status: 429)
          : jsonResponse({'detail': _stepGone}, status: 400),
    );

    expect(find.text(limited), findsOneWidget);
    expect(find.text(_stepGone), findsNothing);
    expect(find.text('location gate'), findsNothing);
  });

  testWidgets('when the sign-in after a finished sign-up cannot connect, '
      'that is what shows', (tester) async {
    await _pumpAndSubmit(
      tester,
      backend: (o) async => o.path == '/auth/login'
          ? throw DioException(
              requestOptions: o,
              type: DioExceptionType.connectionError,
            )
          : jsonResponse({'detail': _stepGone}, status: 400),
    );

    expect(find.text(NetworkException().message), findsOneWidget);
    expect(find.text(_stepGone), findsNothing);
  });

  testWidgets('a Google account completes sign-up without a password login', (
    tester,
  ) async {
    final requests = await _pumpAndSubmit(
      tester,
      draft: {..._draft}..remove('password'),
      backend: (o) async =>
          jsonResponse({'message': 'Registration completed successfully'}),
    );

    expect(requests.map((r) => r.path), ['/auth/register/profile']);
    expect(find.text('location gate'), findsOneWidget);
    expect(
      await const FlutterSecureStorage().read(key: 'registration_draft'),
      isNull,
    );
  });

  testWidgets('an artisan is offered identity verification next', (
    tester,
  ) async {
    await _pumpAndSubmit(
      tester,
      userType: UserType.artisan,
      draft: {..._draft, 'userType': 'artisan'},
      backend: (o) async => o.path == '/auth/login'
          ? _loginOk()
          : jsonResponse({'message': 'Registration completed successfully'}),
    );

    expect(find.text('verification offer'), findsOneWidget);
    expect(find.text('location gate'), findsNothing);
  });
}
