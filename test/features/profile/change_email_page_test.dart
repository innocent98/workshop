import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workchop/core/models/user.dart';
import 'package:workchop/core/providers/auth_provider.dart';
import 'package:workchop/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:workchop/features/profile/presentation/pages/change_email_page.dart';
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

class _FakeAuth extends AuthNotifier {
  User? saved;
  String? savedToken;

  @override
  Future<User?> build() async => _user;

  @override
  Future<void> updateUser(User user, {String? token, int? session}) async {
    saved = user;
    savedToken = token;
    state = AsyncValue.data(user);
  }
}

ResponseBody _refusal(int status, String code, String message) => jsonResponse({
  'detail': {'code': code, 'message': message},
}, status: status);

ResponseBody _confirmed({bool googleRemoved = false}) => jsonResponse({
  'success': true,
  'message': 'ok',
  'token': 'new-token',
  'user': {'email': 'new@example.com'},
  'google_sign_in_removed': googleRemoved,
});

late _FakeAuth _auth;
late List<RequestOptions> _requests;
String? _outcome;

Future<void> _open(
  WidgetTester tester,
  FakeHandler handler, {
  Future<String?> Function()? google,
}) async {
  _outcome = null;
  tester.view
    ..physicalSize = const Size(375, 812)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _auth = _FakeAuth();
  FakeHttpAdapter? adapter;
  final source = ProfileRemoteDataSource(
    dio: fakeDio(handler, adapter: (a) => adapter = a),
  );
  _requests = adapter!.requests;

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(() => _auth),
        profileRemoteDataSourceProvider.overrideWithValue(source),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              ref.watch(authProvider);
              return Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    _outcome = await Navigator.of(context).push<String>(
                      MaterialPageRoute(
                        builder: (_) => ChangeEmailPage(
                          currentEmail: _user.email,
                          requestGoogleToken: google ?? () async => null,
                        ),
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _sendCode(WidgetTester tester, {String password = 'pw'}) async {
  await tester.enterText(
    find.byKey(const Key('change_email_address')),
    ' New@Example.com ',
  );
  await tester.enterText(
    find.byKey(const Key('change_email_password')),
    password,
  );
  await tester.tap(find.text('Send code'));
  await tester.pumpAndSettle();
}

Future<void> _enterCode(WidgetTester tester, String code) async {
  await tester.enterText(find.byType(TextField), code);
  await tester.tap(find.text('Confirm email'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sends the code, confirms it and stores the new session', (
    tester,
  ) async {
    await _open(tester, (o) async {
      return o.path.endsWith('change-request')
          ? jsonResponse({'success': true})
          : _confirmed();
    });

    await _sendCode(tester);
    expect(find.textContaining('new@example.com'), findsOneWidget);
    expect(_requests.single.data, {
      'new_email': 'new@example.com',
      'password': 'pw',
    });
    expect(_auth.saved, isNull, reason: 'nothing changes before the code');

    await _enterCode(tester, '123456');

    expect(_requests.last.data, {'code': '123456'});
    expect(_auth.saved?.email, 'new@example.com');
    expect(_auth.savedToken, 'new-token');
    expect(_outcome, 'Email changed to new@example.com');
  });

  testWidgets('says when Google sign-in was turned off', (tester) async {
    await _open(tester, (o) async {
      return o.path.endsWith('change-request')
          ? jsonResponse({'success': true})
          : _confirmed(googleRemoved: true);
    });

    await _sendCode(tester);
    await _enterCode(tester, '123456');

    expect(
      _outcome,
      contains('Google sign-in with your old address is now off'),
    );
  });

  testWidgets('a wrong code keeps the user on the code step', (tester) async {
    await _open(tester, (o) async {
      return o.path.endsWith('change-request')
          ? jsonResponse({'success': true})
          : _refusal(400, 'invalid_code', 'That code is not correct.');
    });

    await _sendCode(tester);
    await _enterCode(tester, '000000');

    expect(find.text('That code is not correct.'), findsOneWidget);
    expect(find.text('Confirm email'), findsOneWidget);
    expect(_auth.saved, isNull);
  });

  testWidgets('a refused address shows the reason on the first step', (
    tester,
  ) async {
    await _open(
      tester,
      (o) async => _refusal(409, 'email_unavailable', 'Try a different one.'),
    );

    await _sendCode(tester);

    expect(find.text('Try a different one.'), findsOneWidget);
    expect(find.text('Send code'), findsOneWidget);
  });

  testWidgets('offline says no code was sent', (tester) async {
    await _open(tester, connectionError);

    await _sendCode(tester);

    expect(find.textContaining('No code was sent'), findsOneWidget);
  });

  testWidgets('a Google account confirms with Google instead of a password', (
    tester,
  ) async {
    var prompts = 0;
    await _open(
      tester,
      (o) async => (o.data as Map).containsKey('google_token')
          ? jsonResponse({'success': true})
          : _refusal(400, 'reauth_required', 'Sign in with Google again.'),
      google: () async {
        prompts++;
        return 'fresh-google-token';
      },
    );

    await _sendCode(tester, password: '');
    expect(find.byKey(const Key('change_email_password')), findsNothing);

    await tester.tap(find.text('Confirm with Google'));
    await tester.pumpAndSettle();

    expect(prompts, 1);
    expect(_requests.last.data, {
      'new_email': 'new@example.com',
      'google_token': 'fresh-google-token',
    });
    expect(find.text('Confirm email'), findsOneWidget);
  });

  testWidgets(
    'leaving the page mid-confirmation still stores the new session',
    (tester) async {
      final answer = Completer<ResponseBody>();
      await _open(tester, (o) async {
        if (o.path.endsWith('change-request')) {
          return jsonResponse({'success': true});
        }
        return answer.future;
      });
      await _sendCode(tester);
      await tester.enterText(find.byType(TextField), '123456');
      await tester.tap(find.text('Confirm email'));
      await tester.pump();

      Navigator.of(tester.element(find.byType(ChangeEmailPage))).pop();
      await tester.pumpAndSettle();
      answer.complete(_confirmed());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(_auth.savedToken, 'new-token');
    },
  );
}
