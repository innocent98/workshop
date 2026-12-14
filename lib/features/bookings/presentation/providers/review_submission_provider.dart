import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../data/datasources/review_remote_datasource.dart';
import 'artisan_bookings_provider.dart';

final reviewRemoteDataSourceProvider = Provider<ReviewRemoteDataSource>(
  (ref) => ReviewRemoteDataSource(),
);

/// Booking ids whose review is being sent.
final reviewSubmissionProvider =
    NotifierProvider<ReviewSubmissionNotifier, Set<int>>(
      ReviewSubmissionNotifier.new,
    );

class ReviewSubmissionNotifier extends Notifier<Set<int>> {
  @override
  Set<int> build() => const <int>{};

  /// Sends the review. [reviewed] is true when the server now holds one.
  Future<({bool reviewed, String message})> submit({
    required int bookingId,
    required double rating,
    String? reviewText,
    bool isAnonymous = false,
  }) async {
    if (state.contains(bookingId)) {
      return (reviewed: false, message: 'Your review is already being sent.');
    }
    state = {...state, bookingId};
    try {
      await ref
          .read(reviewRemoteDataSourceProvider)
          .createReview(
            bookingId: bookingId,
            rating: rating,
            reviewText: reviewText,
            isAnonymous: isAnonymous,
          );
      _markReviewed(bookingId);
      return (reviewed: true, message: 'Review submitted');
    } on ApiException catch (e) {
      if (e.message.toLowerCase().contains('review already exists')) {
        _markReviewed(bookingId);
        return (reviewed: true, message: 'Review was already submitted');
      }
      return (reviewed: false, message: userMessage(e));
    } catch (e) {
      return (reviewed: false, message: userMessage(e));
    } finally {
      if (ref.mounted) state = {...state}..remove(bookingId);
    }
  }

  void _markReviewed(int bookingId) {
    if (!ref.mounted) return;
    ref.read(artisanBookingsProvider.notifier).markReviewed(bookingId);
  }
}
