import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workchop/core/models/user.dart';
import 'package:workchop/core/providers/auth_provider.dart';
import 'package:workchop/features/artisan_profile/domain/models/artisan_profile.dart';
import 'package:workchop/features/client_profile/domain/models/client_profile.dart';
import 'package:workchop/features/client_profile/presentation/providers/client_profile_provider.dart';
import 'package:workchop/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:workchop/features/profile/presentation/pages/artisan_profile_edit_page.dart';
import 'package:workchop/features/profile/presentation/pages/change_email_page.dart';
import 'package:workchop/features/profile/presentation/pages/profile_page.dart';
import 'package:workchop/features/profile/presentation/providers/profile_actions_provider.dart';
import 'package:workchop/features/services/presentation/providers/services_provider.dart';

import '../../helpers/fake_http_adapter.dart';

const _placeholder = 'g0123456789';

class _FakeAuth extends AuthNotifier {
  User? saved;

  @override
  Future<User?> build() async => const User(
    id: 'user-1',
    fullName: 'Test User',
    email: 'a@example.invalid',
    phoneNumber: _placeholder,
    role: UserRole.client,
    userType: 'client',
  );

  @override
  Future<void> updateUser(User user, {String? token}) async {
    saved = user;
    state = AsyncValue.data(user);
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  required List<Override> overrides,
}) async {
  tester.view
    ..physicalSize = const Size(375, 812)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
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
}

void main() {
  testWidgets('a client can open profile editing and the email change', (
    tester,
  ) async {
    await _pump(
      tester,
      const ProfilePage(),
      overrides: [
        authProvider.overrideWith(_FakeAuth.new),
        clientProfileProvider.overrideWith(
          (ref) async => ClientProfile(
            id: 'user-1',
            fullName: 'Test User',
            email: 'a@example.invalid',
            phoneNumber: _placeholder,
            isEmailVerified: true,
            isActive: true,
            createdAt: DateTime(2026),
          ),
        ),
      ],
    );

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Not added yet'), findsOneWidget);
    expect(find.text(_placeholder), findsNothing);

    await tester.ensureVisible(find.text('Email'));
    await tester.tap(find.text('Email'));
    await tester.pumpAndSettle();

    expect(find.byType(ChangeEmailPage), findsOneWidget);
  });

  testWidgets('artisan edit hides a placeholder number and can clear the bio', (
    tester,
  ) async {
    FakeHttpAdapter? adapter;
    final source = ProfileRemoteDataSource(
      dio: fakeDio((o) async {
        if (o.path.endsWith('/services') && o.method == 'GET') {
          return jsonResponse([
            {'id': 1, 'name': 'Plumbing'},
          ]);
        }
        return jsonResponse({});
      }, adapter: (a) => adapter = a),
    );
    final auth = _FakeAuth();

    await _pump(
      tester,
      const ArtisanProfileEditPage(
        profile: ArtisanProfile(
          id: 'user-1',
          fullName: 'Test Artisan',
          bio: 'Old bio',
          availabilityStatus: AvailabilityStatus.available,
          totalJobsCompleted: 0,
          averageRating: 0,
        ),
        phoneNumber: _placeholder,
      ),
      overrides: [
        authProvider.overrideWith(() => auth),
        profileRemoteDataSourceProvider.overrideWithValue(source),
        servicesProvider.overrideWith((ref) async => []),
        serviceCategoriesProvider.overrideWith((ref) async => []),
      ],
    );

    expect(find.text(_placeholder), findsNothing);
    await tester.enterText(find.widgetWithText(TextField, 'Old bio'), '');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final RequestOptions update = adapter!.requests.firstWhere(
      (r) => r.method == 'PUT' && r.path == '/profiles/artisans/me',
    );
    final body = update.data as Map<String, dynamic>;
    expect(body['bio'], '');
    expect(body.containsKey('phone_number'), isFalse);
    expect(auth.saved?.fullName, 'Test Artisan');
  });
}
