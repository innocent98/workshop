import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/text/text_widgets.dart';

/// Shown to both sides while the team decides a refund request.
class RefundReviewNotice extends StatelessWidget {
  const RefundReviewNotice({super.key, required this.forArtisan, this.reason});

  final bool forArtisan;
  final String? reason;

  static const Color _ink = Color(0xFF8A5A00);

  @override
  Widget build(BuildContext context) {
    final text = (reason ?? '').trim();
    return Container(
      key: const Key('refund_review_notice'),
      width: double.infinity,
      padding: EdgeInsets.all(10.r),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6E5),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.hourglass_top, size: 16.r, color: _ink),
          SizedBox(width: 6.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BodyText(
                  'Refund under review',
                  size: BodySize.small,
                  fontWeight: FontWeight.w600,
                  color: _ink,
                ),
                BodyText(
                  forArtisan
                      ? "The customer asked for a refund. Don't start or "
                            'continue this job. Payment is on hold until our '
                            'team decides.'
                      : 'Our team is reviewing your request. Your payment is '
                            'held until we decide whether to refund you or pay '
                            'the artisan.',
                  size: BodySize.small,
                  color: AppColors.textPrimary,
                ),
                if (text.isNotEmpty)
                  BodyText(
                    forArtisan
                        ? "Customer's reason: $text"
                        : 'Your reason: $text',
                    size: BodySize.small,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
