import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/auth_provider.dart';
import '../../domain/models/reviews_data.dart';
import 'artisan_public_profile_providers.dart';
import 'report_review_provider.dart';

/// The reviews customers left the signed-in artisan, a page at a time.
final myReviewsProvider =
    AsyncNotifierProvider.autoDispose<MyReviewsNotifier, ReviewsData>(
      MyReviewsNotifier.new,
    );

class MyReviewsNotifier extends AsyncNotifier<ReviewsData> {
  int _page = 1;
  bool _loadingMore = false;

  /// Bumped on every reload, so a late page from before it is dropped.
  int _generation = 0;

  @override
  Future<ReviewsData> build() async {
    _page = 1;
    _generation++;
    _loadingMore = false;
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) {
      // On a cold start from a push sign-in is still loading. Stay loading:
      // the id arriving rebuilds this.
      final signingIn = ref.watch(authProvider.select((a) => a.isLoading));
      return signingIn
          ? Completer<ReviewsData>().future
          : Future.value(ReviewsData.empty());
    }
    return ref
        .watch(artisanPublicProfileRepositoryProvider)
        .getArtisanReviews(userId);
  }

  /// Appends the next page. Returns false when it could not be fetched.
  Future<bool> loadMore() async {
    final current = state.value;
    final userId = ref.read(currentUserIdProvider);
    // While a refresh runs the old list is still on screen; its next page
    // would not belong to the new one.
    if (current == null || userId == null || _loadingMore || state.isLoading) {
      return true;
    }
    _loadingMore = true;
    final generation = _generation;
    try {
      final next = await ref
          .read(artisanPublicProfileRepositoryProvider)
          .getArtisanReviews(userId, page: _page + 1);
      if (!ref.mounted || generation != _generation) return true;
      _page += 1;
      // A review posted since the last page shifts older ones onto this one.
      final seen = {for (final review in current.reviews) review.id};
      final added = next.reviews.where((r) => !seen.contains(r.id)).toList();
      state = AsyncValue.data(
        ReviewsData(
          reviews: [...current.reviews, ...added],
          // An empty page means there is nothing left to ask for.
          total: next.reviews.isEmpty ? current.reviews.length : next.total,
          averageRating: next.averageRating,
          ratingDistribution: next.ratingDistribution,
        ),
      );
      return true;
    } catch (_) {
      return generation != _generation;
    } finally {
      if (generation == _generation) _loadingMore = false;
    }
  }
}
