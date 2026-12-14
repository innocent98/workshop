import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workchop/core/models/user.dart';
import 'package:workchop/core/providers/auth_provider.dart';
import 'package:workchop/core/providers/registration_provider.dart';
import 'package:workchop/core/providers/session_reset.dart';
import 'package:workchop/core/services/push_token_gateway.dart';
import 'package:workchop/core/services/token_storage_service.dart';
import 'package:workchop/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:workchop/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:workchop/features/client_profile/domain/models/client_profile.dart';
import 'package:workchop/features/client_profile/presentation/providers/client_profile_provider.dart';
import 'package:workchop/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:workchop/features/profile/presentation/pages/change_email_page.dart';
import 'package:workchop/features/profile/presentation/pages/profile_page.dart';
import 'package:workchop/features/profile/presentation/providers/profile_actions_provider.dart';

import '../../helpers/fake_http_adapter.dart';

const _user = User(
  id: 'user-1',
  fullName: 'Test User',
  email: 'old@example.invalid',
  phoneNumber: '+2340000000000',
  role: UserRole.client,
  userType: 'client',
);

class _Push implements PushTokenGateway {
  int syncCalls = 0;

  @override
  Future<void> sync() async => syncCalls++;

  @override
  Future<void> unregister() async {}
}

/// The answer to the request that replaces the token, held until completed.
late Completer<ResponseBody> _answer;

/// The answer to `/auth/logout`, so a sign-out can be kept in progress.
late Completer<ResponseBody> _logoutAnswer;
late _Push _push;

Future<ProviderContainer> _pump(WidgetTester tester, Widget home) async {
  SharedPreferences.setMockInitialValues({
    'user_data': jsonEncode(_user.toJson()),
  });
  FlutterSecureStorage.setMockInitialValues({'auth_token': 'old-token'});
  _answer = Completer<ResponseBody>();
  _logoutAnswer = Completer<ResponseBody>();
  _push = _Push();
  tester.view
    ..physicalSize = const Size(375, 812)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(
          AuthRepositoryImpl(
            AuthRemoteDataSource(dio: fakeDio((o) => _logoutAnswer.future)),
          ),
        ),
        pushTokenGatewayProvider.overrideWithValue(_push),
        sessionResetDelayProvider.overrideWithValue(Duration.zero),
        profileRemoteDataSourceProvider.overrideWithValue(
          ProfileRemoteDataSource(dio: fakeDio((o) => _answer.future)),
        ),
        clientProfileProvider.overrideWith(
          (ref) async => ClientProfile(
            id: 'user-1',
            fullName: 'Test User',
            email: 'old@example.invalid',
            phoneNumber: '+2340000000000',
            isEmailVerified: true,
            isActive: true,
            createdAt: DateTime(2026),
          ),
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              ref.watch(authProvider);
              return home;
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byWidget(home)));
}

Future<void> _startPasswordChange(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Change Password'));
  await tester.tap(find.text('Change Password'));
  await tester.pumpAndSettle();
  for (final (label, value) in [
    ('Current password', 'First-password-1'),
    ('New password', 'Another-password-3'),
    ('Confirm new password', 'Another-password-3'),
  ]) {
    await tester.enterText(find.widgetWithText(TextField, label), value);
  }
  await tester.tap(find.text('Update'));
  await tester.pump();
}

/// Both steps of the email change, leaving the confirmation unanswered.
Future<void> _startEmailConfirmation(WidgetTester tester) async {
  final confirmation = _answer;
  _answer = Completer<ResponseBody>()
    ..complete(jsonResponse({'success': true}));
  await tester.enterText(
    find.byKey(const Key('change_email_address')),
    'new@example.com',
  );
  await tester.enterText(find.byKey(const Key('change_email_password')), 'pw');
  await tester.tap(find.text('Send code'));
  await tester.pumpAndSettle();
  _answer = confirmation;
  await tester.enterText(find.byType(TextField), '123456');
  await tester.tap(find.text('Confirm email'));
  await tester.pump();
}

ResponseBody _passwordChanged() => jsonResponse({'token': 'replacement-token'});

ResponseBody _emailChanged() => jsonResponse({
  'token': 'replacement-token',
  'user': {'email': 'new@example.com'},
  'google_sign_in_removed': false,
});

Future<void> _expectSignedOut(ProviderContainer container) async {
  expect(await TokenStorageService().getToken(), isNull);
  final prefs = await SharedPreferences.getInstance();
  expect(prefs.getString('user_data'), isNull);
  expect(container.read(authProvider).value, isNull);
}

void main() {
  final paths =
      <
        String,
        ({
          Widget page,
          Future<void> Function(WidgetTester) start,
          ResponseBody Function() answer,
        })
      >{
        'password change': (
          page: const ProfilePage(),
          start: _startPasswordChange,
          answer: _passwordChanged,
        ),
        'email change': (
          page: ChangeEmailPage(
            currentEmail: _user.email,
            requestGoogleToken: () async => null,
          ),
          start: _startEmailConfirmation,
          answer: _emailChanged,
        ),
      };

  for (final MapEntry(key: name, value: path) in paths.entries) {
    testWidgets('$name stores the replacement token', (tester) async {
      await _pump(tester, path.page);
      await path.start(tester);

      _answer.complete(path.answer());
      await tester.pumpAndSettle();

      expect(await TokenStorageService().getToken(), 'replacement-token');
    });

    testWidgets('$name answered after a sign-out does not sign back in', (
      tester,
    ) async {
      final container = await _pump(tester, path.page);
      await path.start(tester);

      _logoutAnswer.complete(jsonResponse({'message': 'ok'}));
      final signOut = container.read(authProvider.notifier).logout();
      await tester.pump(const Duration(seconds: 1));
      await signOut;
      _answer.complete(path.answer());
      await tester.pump(const Duration(seconds: 1));

      await _expectSignedOut(container);
      expect(_push.syncCalls, 1, reason: 'only the one at start-up');
    });

    testWidgets('$name answered during a sign-out stores nothing', (
      tester,
    ) async {
      final container = await _pump(tester, path.page);
      await path.start(tester);

      final signOut = container.read(authProvider.notifier).logout();
      await tester.pump();
      _answer.complete(path.answer());
      await tester.pump(const Duration(seconds: 1));

      expect(
        await TokenStorageService().getToken(),
        isNot('replacement-token'),
      );

      _logoutAnswer.complete(jsonResponse({'message': 'ok'}));
      await tester.pump(const Duration(seconds: 1));
      await signOut;
      await _expectSignedOut(container);
    });
  }
}
