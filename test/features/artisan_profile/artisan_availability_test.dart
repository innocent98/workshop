import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/features/artisan_profile/data/models/artisan_public_profile_response_model.dart';
import 'package:workchop/features/artisan_profile/domain/models/rating_distribution.dart';
import 'package:workchop/features/artisan_profile/domain/models/reviews_data.dart';
import 'package:workchop/features/artisan_profile/presentation/pages/artisan_profile_page.dart';
import 'package:workchop/features/artisan_profile/presentation/providers/artisan_public_profile_providers.dart';
import 'package:workchop/features/client_home/domain/models/artisan.dart';
import 'package:workchop/features/services/presentation/providers/services_provider.dart';

Map<String, dynamic> _json(String availability) => {
  'id': 'artisan-1',
  'full_name': 'Ada Obi',
  'average_rating': 0.0,
  'total_ratings': 0,
  'total_jobs_completed': 0,
  'availability_status': availability,
};

void main() {
  test('busy and offline artisans are not available', () {
    bool read(String status) => ArtisanPublicProfileResponseModel.fromJson(
      _json(status),
    ).toDomain().isAvailable;

    expect(read('available'), isTrue);
    expect(read('busy'), isFalse);
    expect(read('offline'), isFalse);
  });

  testWidgets('the profile of an unavailable artisan cannot start a booking', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(1125, 2436);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          artisanPublicProfileProvider.overrideWith(
            (ref, id) async => ArtisanPublicProfileResponseModel.fromJson(
              _json('offline'),
            ).toDomain(),
          ),
          artisanReviewsProvider.overrideWith(
            (ref, id) async => ReviewsData(
              reviews: const [],
              total: 0,
              averageRating: 0,
              ratingDistribution: RatingDistribution(
                fiveStar: 0,
                fourStar: 0,
                threeStar: 0,
                twoStar: 0,
                oneStar: 0,
              ),
            ),
          ),
          servicesProvider.overrideWith((ref) async => const []),
        ],
        child: ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, _) => const MaterialApp(
            home: ArtisanProfilePage(
              artisan: Artisan(
                id: 'artisan-1',
                name: 'Ada Obi',
                service: 'Plumbing',
                imageUrl: '',
                avatarUrl: '',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('taking new bookings'), findsOneWidget);
    // No router is mounted, so a live button would throw on tap.
    await tester.tap(find.text('Instant Service'));
    await tester.tap(find.text('Schedule Service'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
