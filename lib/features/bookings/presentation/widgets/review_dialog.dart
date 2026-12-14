import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/text/text_widgets.dart';
import '../providers/review_submission_provider.dart';

class ReviewInput {
  final double rating;
  final String? reviewText;
  final bool isAnonymous;

  const ReviewInput({
    required this.rating,
    required this.reviewText,
    required this.isAnonymous,
  });
}

/// Asks for a rating and sends it. Closing the form sends nothing. True when
/// the job ends up reviewed.
Future<bool> promptReview(
  BuildContext context,
  WidgetRef ref,
  int bookingId,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final submission = ref.read(reviewSubmissionProvider.notifier);
  final input = await showDialog<ReviewInput>(
    context: context,
    builder: (_) => const ReviewDialog(),
  );
  if (input == null) return false;

  final result = await submission.submit(
    bookingId: bookingId,
    rating: input.rating,
    reviewText: input.reviewText,
    isAnonymous: input.isAnonymous,
  );
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(result.message)));
  return result.reviewed;
}

class ReviewDialog extends StatefulWidget {
  const ReviewDialog({super.key});

  @override
  State<ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<ReviewDialog> {
  double _rating = 5.0;
  bool _anonymous = false;
  String? _localError;
  late final TextEditingController _reviewController;

  @override
  void initState() {
    super.initState();
    _reviewController = TextEditingController();
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  void _submit() {
    final comment = _reviewController.text.trim();
    if (comment.length > 1000) {
      setState(() => _localError = 'Comment must be 1000 characters or less');
      return;
    }
    Navigator.of(context).pop(
      ReviewInput(
        rating: _rating,
        reviewText: comment.isEmpty ? null : comment,
        isAnonymous: _anonymous,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dialogWidth = MediaQuery.of(context).size.width * 0.94;
    return Dialog(
      insetPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 24.h),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18.r)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: dialogWidth > 560 ? 560 : dialogWidth,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 14.h),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.star_rate_rounded,
                      color: AppColors.primary,
                      size: 22.r,
                    ),
                    SizedBox(width: 8.w),
                    const Expanded(
                      child: Text(
                        'Rate Artisan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                      tooltip: 'Close',
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                const Text(
                  'How was the service?',
                  style: TextStyle(fontSize: 13),
                ),
                SizedBox(height: 10.h),
                DropdownButtonFormField<double>(
                  initialValue: _rating,
                  items: List.generate(9, (index) {
                    final value = 1.0 + (index * 0.5);
                    return DropdownMenuItem(
                      value: value,
                      child: Text(value.toStringAsFixed(1)),
                    );
                  }),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _rating = value);
                  },
                  decoration: const InputDecoration(
                    labelText: 'Rating',
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 12.h),
                TextField(
                  controller: _reviewController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Comment (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 8.h),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _anonymous,
                  onChanged: (value) =>
                      setState(() => _anonymous = value ?? false),
                  title: const Text('Post anonymously'),
                ),
                if (_localError != null)
                  BodyText(
                    _localError!,
                    size: BodySize.small,
                    color: Colors.red,
                  ),
                SizedBox(height: 10.h),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          'Not now',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _submit,
                        child: const Text(
                          'Submit Review',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
