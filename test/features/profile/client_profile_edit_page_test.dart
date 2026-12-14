import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workchop/core/models/user.dart';
import 'package:workchop/core/providers/auth_provider.dart';
import 'package:workchop/features/client_profile/data/datasources/client_profile_remote_datasource.dart';
import 'package:workchop/features/client_profile/domain/models/client_profile.dart';
import 'package:workchop/features/client_profile/presentation/pages/client_profile_edit_page.dart';
import 'package:workchop/features/client_profile/presentation/providers/client_profile_provider.dart';

import '../../helpers/fake_http_adapter.dart';

class _FakeAuth extends AuthNotifier {
  User? saved;

  @override
  Future<User?> build() async => const User(
    id: 'user-1',
    fullName: 'Old Name',
    email: 'a@example.invalid',
    phoneNumber: '08030000000',
    role: UserRole.client,
    userType: 'client',
  );

  @override
  Future<void> updateUser(User user, {String? token, int? session}) async {
    saved = user;
    state = AsyncValue.data(user);
  }
}

ClientProfile _profile({String phone = '08030000000'}) => ClientProfile(
  id: 'user-1',
  fullName: 'Old Name',
  email: 'a@example.invalid',
  phoneNumber: phone,
  bio: 'Old bio',
  isEmailVerified: true,
  isActive: true,
  createdAt: DateTime(2026),
);

ResponseBody _saved(Map<String, dynamic> sent) => jsonResponse({
  'id': 'user-1',
  'full_name': sent['full_name'],
  'email': 'a@example.invalid',
  'phone_number': sent['phone_number'] ?? 'g0123456789',
  'bio': sent['bio'] == '' ? null : sent['bio'],
  'is_email_verified': true,
  'is_active': true,
  'created_at': '2026-01-01T00:00:00Z',
});

late _FakeAuth _auth;
late List<RequestOptions> _requests;

Future<void> _open(
  WidgetTester tester,
  FakeHandler handler, {
  ClientProfile? profile,
}) async {
  tester.view
    ..physicalSize = const Size(375, 812)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _auth = _FakeAuth();
  FakeHttpAdapter? adapter;
  final source = ClientProfileRemoteDataSource(
    dio: fakeDio(handler, adapter: (a) => adapter = a),
  );
  _requests = adapter!.requests;

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(() => _auth),
        clientProfileRemoteDataSourceProvider.overrideWithValue(source),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              ref.watch(authProvider);
              return Scaffold(
                body: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ClientProfileEditPage(profile: profile ?? _profile()),
                    ),
                  ),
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

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.text('Save changes'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('saves name, phone and bio and updates the cached user', (
    tester,
  ) async {
    await _open(tester, (o) async => _saved(o.data as Map<String, dynamic>));

    await tester.enterText(find.byKey(const Key('profile_full_name')), 'Ada O');
    await tester.enterText(
      find.byKey(const Key('profile_phone')),
      '08031234567',
    );
    await tester.enterText(find.byKey(const Key('profile_bio')), '');
    await _save(tester);

    expect(_requests.single.method, 'PUT');
    expect(_requests.single.data, {
      'full_name': 'Ada O',
      'phone_number': '08031234567',
      'bio': '',
    });
    expect(_auth.saved?.fullName, 'Ada O');
    expect(_auth.saved?.phoneNumber, '08031234567');
    expect(_auth.saved?.bio, '');
    expect(find.text('Save changes'), findsNothing);
  });

  testWidgets('invalid input is stopped before any request', (tester) async {
    await _open(tester, (o) async => _saved(o.data as Map<String, dynamic>));

    await tester.enterText(find.byKey(const Key('profile_full_name')), 'A');
    await tester.enterText(find.byKey(const Key('profile_phone')), '12345');
    await _save(tester);

    expect(find.text('Enter your full name'), findsOneWidget);
    expect(find.text('Please enter a valid phone number'), findsOneWidget);
    expect(_requests, isEmpty);
  });

  testWidgets('a placeholder number is hidden and not sent', (tester) async {
    await _open(
      tester,
      (o) async => _saved(o.data as Map<String, dynamic>),
      profile: _profile(phone: 'g0123456789'),
    );

    expect(find.text('g0123456789'), findsNothing);
    await _save(tester);

    expect((_requests.single.data as Map).containsKey('phone_number'), isFalse);
  });

  testWidgets('a refused save says nothing changed and keeps the input', (
    tester,
  ) async {
    await _open(
      tester,
      (o) async => jsonResponse({
        'detail': 'Phone number already registered',
      }, status: 400),
    );

    await _save(tester);

    expect(
      find.text("Your changes weren't saved. Phone number already registered"),
      findsOneWidget,
    );
    expect(find.text('Save changes'), findsOneWidget);
    expect(_auth.saved, isNull);
  });
}
