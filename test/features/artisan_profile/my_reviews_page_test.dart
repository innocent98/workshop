import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/core/models/user.dart';
import 'package:workchop/core/network/api_exception.dart';
import 'package:workchop/core/providers/auth_provider.dart';
import 'package:workchop/features/artisan_profile/data/models/reviews_response_model.dart';
import 'package:workchop/features/artisan_profile/domain/models/reviews_data.dart';
import 'package:workchop/features/artisan_profile/domain/repositories/artisan_public_profile_repository.dart';
import 'package:workchop/features/artisan_profile/presentation/pages/my_reviews_page.dart';
import 'package:workchop/features/artisan_profile/presentation/providers/my_reviews_provider.dart';
import 'package:workchop/features/artisan_profile/presentation/providers/artisan_public_profile_providers.dart';
import 'package:workchop/features/artisan_profile/presentation/providers/report_review_provider.dart';

Map<String, dynamic> _review(int id, {String? response, String? name}) => {
  'id': id,
  'customer_id': '00000000-0000-0000-0000-00000000000$id',
  'rating': 4.0,
  'review_text': 'Comment number $id',
  'customer_name': name,
  'artisan_response': response,
  'created_at': '2030-05-0${id}T12:00:00Z',
};

ReviewsData _data(List<Map<String, dynamic>> reviews, {int? total}) =>
    ReviewsResponseModel.fromJson({
      'reviews': reviews,
      'total': total ?? reviews.length,
      'average_rating': reviews.isEmpty ? 0 : 4.0,
      'rating_distribution': {'4': total ?? reviews.length},
    }).toDomain();

class _Reviews extends Fake implements ArtisanPublicProfileRepository {
  _Reviews(this.pages);

  /// One entry per page; an [Exception] entry is thrown.
  final List<Object> pages;
  final List<(String, int)> calls = [];

  @override
  Future<ReviewsData> getArtisanReviews(
    String artisanId, {
    int page = 1,
  }) async {
    calls.add((artisanId, page));
    final result = pages[calls.length - 1];
    if (result is Completer<ReviewsData>) return result.future;
    if (result is Exception) throw result;
    return result as ReviewsData;
  }
}

/// Auth that has not finished loading, as on a cold start from a push.
class _SlowAuth extends AuthNotifier {
  _SlowAuth(this.user);
  final Completer<User?> user;

  @override
  Future<User?> build() => user.future;
}

Future<void> _pump(
  WidgetTester tester,
  _Reviews repository, {
  Completer<User?>? auth,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.physicalSize = const Size(1125, 2436);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        if (auth == null)
          currentUserIdProvider.overrideWithValue('artisan-1')
        else
          authProvider.overrideWith(() => _SlowAuth(auth)),
        artisanPublicProfileRepositoryProvider.overrideWithValue(repository),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => const MaterialApp(home: MyReviewsPage()),
      ),
    ),
  );
  // A spinner never settles.
  if (auth == null) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('waits for sign-in instead of claiming there are no reviews', (
    tester,
  ) async {
    final auth = Completer<User?>();
    final repository = _Reviews([
      _data([_review(1)]),
    ]);
    await _pump(tester, repository, auth: auth);

    expect(find.text('No reviews yet'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    auth.complete(
      const User(
        id: 'artisan-1',
        fullName: 'Test Artisan',
        email: 'a@example.invalid',
        phoneNumber: 'g0123456789',
        role: UserRole.artisan,
        userType: 'artisan',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Comment number 1'), findsOneWidget);
  });

  testWidgets('no further page is asked for while refreshing', (tester) async {
    final refresh = Completer<ReviewsData>();
    final repository = _Reviews([
      _data([_review(1)], total: 2),
      refresh,
    ]);
    await _pump(tester, repository);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MyReviewsPage)),
    );
    container.invalidate(myReviewsProvider);
    await tester.pump();
    await tester.ensureVisible(find.text('Load more'));
    await tester.tap(find.text('Load more'));
    await tester.pump();

    expect(repository.calls, hasLength(2));

    refresh.complete(_data([_review(3)], total: 1));
    await tester.pumpAndSettle();
    expect(find.text('Comment number 3'), findsOneWidget);
  });

  testWidgets('a late page does not overwrite a refreshed list', (
    tester,
  ) async {
    final late = Completer<ReviewsData>();
    final repository = _Reviews([
      _data([_review(1)], total: 2),
      late,
      _data([_review(3)], total: 1),
    ]);
    await _pump(tester, repository);

    await tester.ensureVisible(find.text('Load more'));
    await tester.tap(find.text('Load more'));
    await tester.pump();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MyReviewsPage)),
    );
    await container.refresh(myReviewsProvider.future);
    await tester.pumpAndSettle();
    late.complete(_data([_review(2)], total: 2));
    await tester.pumpAndSettle();

    expect(find.text('Comment number 3'), findsOneWidget);
    expect(find.text('Comment number 1'), findsNothing);
    expect(find.text('Comment number 2'), findsNothing);
  });

  testWidgets('shows each rating, comment, date and the reply', (tester) async {
    final repository = _Reviews([
      _data([
        _review(1, name: 'Bola A', response: 'Glad to help you.'),
        _review(2),
      ]),
    ]);
    await _pump(tester, repository);

    expect(repository.calls, [('artisan-1', 1)]);
    expect(find.text('4.0'), findsOneWidget);
    expect(find.text('2 reviews'), findsOneWidget);
    expect(find.text('Bola A'), findsOneWidget);
    expect(find.text('Anonymous'), findsOneWidget);
    expect(find.text('Comment number 1'), findsOneWidget);
    expect(find.textContaining('1 May, 2030'), findsOneWidget);
    expect(find.text('Your reply'), findsOneWidget);
    expect(find.text('Glad to help you.'), findsOneWidget);
    expect(find.text('Load more'), findsNothing);
  });

  testWidgets('loads the next page and keeps the list if that fails', (
    tester,
  ) async {
    final repository = _Reviews([
      _data([_review(1)], total: 2),
      NetworkException(),
      _data([_review(2)], total: 2),
    ]);
    await _pump(tester, repository);

    await tester.ensureVisible(find.text('Load more'));
    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();
    expect(find.text('Comment number 1'), findsOneWidget);
    expect(find.text('Comment number 2'), findsNothing);

    await tester.ensureVisible(find.text('Load more'));
    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();

    expect(repository.calls.map((c) => c.$2), [1, 2, 2]);
    await tester.scrollUntilVisible(find.text('Comment number 2'), 200);
    expect(find.text('Load more'), findsNothing);
  });

  testWidgets('says so when there are no reviews yet', (tester) async {
    await _pump(tester, _Reviews([_data(const [])]));

    expect(find.text('No reviews yet'), findsOneWidget);
  });

  testWidgets('offers a retry after a failure', (tester) async {
    final repository = _Reviews([
      ApiException('Failed to fetch reviews', 500),
      _data([_review(1)]),
    ]);
    await _pump(tester, repository);

    expect(find.text("We couldn't load your reviews"), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Comment number 1'), findsOneWidget);
  });
}
