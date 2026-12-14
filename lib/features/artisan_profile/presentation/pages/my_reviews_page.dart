import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/widgets/common/error_state.dart';
import '../../../../core/widgets/text/text_widgets.dart';
import '../../domain/models/reviews_data.dart';
import '../providers/my_reviews_provider.dart';
import '../widgets/rating_distribution.dart';
import '../widgets/review_item_widget.dart';

class MyReviewsPage extends ConsumerStatefulWidget {
  const MyReviewsPage({super.key});

  @override
  ConsumerState<MyReviewsPage> createState() => _MyReviewsPageState();
}

class _MyReviewsPageState extends ConsumerState<MyReviewsPage> {
  bool _loadingMore = false;

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    final messenger = ScaffoldMessenger.of(context);
    final loaded = await ref.read(myReviewsProvider.notifier).loadMore();
    if (!loaded) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Couldn't load more reviews. Please try again."),
        ),
      );
    }
    if (mounted) setState(() => _loadingMore = false);
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.artisanHome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reviewsAsync = ref.watch(myReviewsProvider);
    // Opened from a push there is nothing underneath to go back to.
    final router = GoRouter.maybeOf(context);

    return PopScope(
      canPop: router == null || router.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: router == null ? null : BackButton(onPressed: _close),
          title: const BodyText(
            'My Reviews',
            size: BodySize.large,
            fontWeight: FontWeight.w500,
          ),
        ),
        body: SafeArea(
          child: reviewsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => ErrorState(
              title: "We couldn't load your reviews",
              error: error,
              onRetry: () => ref.invalidate(myReviewsProvider),
            ),
            data: (data) => RefreshIndicator(
              onRefresh: () => ref.refresh(myReviewsProvider.future),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(AppSizes.spacing),
                children: data.reviews.isEmpty ? _empty() : _reviews(data),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _empty() => [
    SizedBox(height: 120.h),
    const BodyText(
      'No reviews yet',
      size: BodySize.medium,
      fontWeight: FontWeight.w600,
      textAlign: TextAlign.center,
    ),
    SizedBox(height: 8.h),
    const BodyText(
      'Reviews appear here when customers rate your completed jobs.',
      size: BodySize.small,
      color: AppColors.textSecondary,
      textAlign: TextAlign.center,
    ),
  ];

  List<Widget> _reviews(ReviewsData data) {
    final distribution = data.ratingDistribution;
    return [
      BodyText(
        data.averageRating.toStringAsFixed(1),
        size: BodySize.large,
        fontWeight: FontWeight.w700,
      ),
      BodyText(
        data.total == 1 ? '1 review' : '${data.total} reviews',
        size: BodySize.small,
        color: AppColors.textSecondary,
      ),
      SizedBox(height: AppSizes.spacingSmall),
      RatingDistribution(
        distribution: {
          for (var stars = 1; stars <= 5; stars++)
            stars: distribution.percentageFor(stars),
        },
      ),
      SizedBox(height: AppSizes.spacing),
      for (final review in data.reviews)
        ReviewItemWidget(
          key: ValueKey(review.id),
          review: review,
          replyLabel: 'Your reply',
        ),
      if (data.reviews.length < data.total)
        TextButton(
          onPressed: _loadingMore ? null : _loadMore,
          child: Text(_loadingMore ? 'Loading...' : 'Load more'),
        ),
    ];
  }
}
