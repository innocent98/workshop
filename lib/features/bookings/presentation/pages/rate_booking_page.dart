import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/text/text_widgets.dart';
import '../../domain/models/artisan_booking.dart';
import '../providers/artisan_bookings_provider.dart';
import '../providers/review_submission_provider.dart';
import '../widgets/review_dialog.dart';

final _rateBookingProvider = FutureProvider.autoDispose
    .family<ArtisanBooking, int>(
      (ref, bookingId) =>
          ref.watch(artisanBookingsRepositoryProvider).getBooking(bookingId),
    );

/// Where the "rate your artisan" notification lands.
class RateBookingPage extends ConsumerStatefulWidget {
  final int bookingId;

  const RateBookingPage({super.key, required this.bookingId});

  @override
  ConsumerState<RateBookingPage> createState() => _RateBookingPageState();
}

class _RateBookingPageState extends ConsumerState<RateBookingPage> {
  bool _prompted = false;
  bool _rated = false;

  Future<void> _rate() async {
    final reviewed = await promptReview(context, ref, widget.bookingId);
    if (mounted && reviewed) setState(() => _rated = true);
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.clientHome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingAsync = ref.watch(_rateBookingProvider(widget.bookingId));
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
          leading: CloseButton(onPressed: _close),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(24.r),
              child: bookingAsync.when(
                skipLoadingOnRefresh: false,
                loading: () => const CircularProgressIndicator(),
                error: (_, _) => _Message(
                  title: "We couldn't load this job",
                  body: 'Check your connection. Nothing was sent.',
                  actionLabel: 'Try again',
                  onAction: () =>
                      ref.invalidate(_rateBookingProvider(widget.bookingId)),
                ),
                data: _content,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(ArtisanBooking booking) {
    if (_rated || booking.hasReview) {
      return _Message(
        title: "You've rated this job",
        body: 'Thank you. It helps other customers choose.',
        actionLabel: 'Done',
        onAction: _close,
      );
    }
    if (!booking.canBeRated) {
      return _Message(
        title: "This job can't be rated yet",
        body:
            'You can rate it after you confirm it is complete, '
            'from your Bookings tab.',
        actionLabel: 'Done',
        onAction: _close,
      );
    }
    if (!_prompted) {
      _prompted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _rate();
      });
    }
    return _Message(
      busy: ref.watch(reviewSubmissionProvider).contains(widget.bookingId),
      title: 'How did your job go?',
      body:
          '${booking.serviceName ?? 'Your job'} with '
          '${booking.artisanName ?? 'your artisan'}',
      actionLabel: 'Rate Artisan',
      onAction: _rate,
      secondaryLabel: 'Not now',
      onSecondary: _close,
    );
  }
}

class _Message extends StatelessWidget {
  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool busy;

  const _Message({
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onAction,
    this.secondaryLabel,
    this.onSecondary,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BodyText(
          title,
          size: BodySize.large,
          fontWeight: FontWeight.w600,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 8.h),
        BodyText(
          body,
          size: BodySize.medium,
          color: AppColors.textSecondary,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 24.h),
        PrimaryButton(label: actionLabel, onPressed: onAction, isLoading: busy),
        if (secondaryLabel != null)
          TextButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
      ],
    );
  }
}
