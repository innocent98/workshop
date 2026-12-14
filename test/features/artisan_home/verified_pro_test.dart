import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/core/models/user.dart';
import 'package:workchop/core/providers/auth_provider.dart';
import 'package:workchop/core/routes/app_router.dart';
import 'package:workchop/core/widgets/common/verified_badge.dart';
import 'package:workchop/features/artisan_home/presentation/pages/artisan_home_page.dart';
import 'package:workchop/features/artisan_profile/domain/models/artisan_profile.dart';
import 'package:workchop/features/artisan_profile/domain/models/wallet_balance.dart';
import 'package:workchop/features/artisan_profile/domain/repositories/artisan_profile_repository.dart';
import 'package:workchop/features/artisan_profile/presentation/providers/artisan_profile_provider.dart';
import 'package:workchop/features/bookings/domain/models/artisan_booking.dart';
import 'package:workchop/features/bookings/presentation/providers/artisan_bookings_provider.dart';
import 'package:workchop/features/notifications/domain/models/app_notification.dart';
import 'package:workchop/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:workchop/features/profile/presentation/pages/profile_page.dart';

class _Auth extends AuthNotifier {
  @override
  Future<User?> build() async => const User(
    id: 'artisan-1',
    fullName: 'Test Artisan',
    email: 'a@example.invalid',
    phoneNumber: 'g0123456789',
    role: UserRole.artisan,
    userType: 'artisan',
  );
}

class _Profiles extends Fake implements ArtisanProfileRepository {
  _Profiles(this.verified);
  final bool verified;

  @override
  Future<ArtisanProfile> getMyProfile() async => ArtisanProfile(
    id: 'artisan-1',
    fullName: 'Test Artisan',
    availabilityStatus: AvailabilityStatus.available,
    totalJobsCompleted: 3,
    averageRating: 4.6,
    isVerified: verified,
  );

  @override
  Future<WalletBalance> getWalletBalance() async => const WalletBalance(
    totalEarned: 100,
    pendingRelease: 0,
    totalJobsCompleted: 3,
  );
}

class _Bookings extends ArtisanBookingsNotifier {
  @override
  Future<List<ArtisanBooking>> build() async => const [];
}

Future<void> _pump(
  WidgetTester tester,
  Widget page, {
  required bool verified,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view
    ..physicalSize = const Size(1125, 2436)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => page),
      GoRoute(
        path: AppRoutes.myReviews,
        builder: (_, _) => const Scaffold(body: Text('reviews screen')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authProvider.overrideWith(_Auth.new),
        artisanProfileRepositoryProvider.overrideWithValue(_Profiles(verified)),
        artisanBookingsProvider.overrideWith(_Bookings.new),
        notificationsProvider.overrideWith(
          (ref) async => const NotificationListResult(
            notifications: [],
            total: 0,
            unreadCount: 0,
            page: 1,
            pageSize: 20,
          ),
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp.router(routerConfig: router),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final (name, page) in [
    ('dashboard', const ArtisanHomePage()),
    ('own profile', const ProfilePage()),
  ]) {
    testWidgets('a verified artisan sees Verified Pro on the $name', (
      tester,
    ) async {
      await _pump(tester, page, verified: true);

      expect(find.byType(VerifiedProBadge), findsOneWidget);
      expect(find.text('Verified Pro'), findsOneWidget);
    });

    testWidgets('an unverified artisan has no badge on the $name', (
      tester,
    ) async {
      await _pump(tester, page, verified: false);

      expect(find.byType(VerifiedProBadge), findsNothing);
    });

    testWidgets('My Reviews opens from the $name', (tester) async {
      await _pump(tester, page, verified: false);

      final entry = find.textContaining('My Reviews');
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await tester.pumpAndSettle();

      expect(find.text('reviews screen'), findsOneWidget);
    });
  }
}
