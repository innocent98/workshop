import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/text/text_widgets.dart';

/// Dashboard row that opens the artisan's reviews.
class MyReviewsTile extends StatelessWidget {
  final double averageRating;
  final VoidCallback onTap;

  const MyReviewsTile({
    super.key,
    required this.averageRating,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final rating = averageRating > 0
        ? '${averageRating.toStringAsFixed(1)} average rating'
        : 'No ratings yet';
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12.r),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
          side: const BorderSide(color: Color(0xFFE5ECEC)),
        ),
        leading: Icon(Icons.star_rounded, color: AppColors.primary, size: 24.r),
        title: const BodyText(
          'My Reviews',
          size: BodySize.medium,
          fontWeight: FontWeight.w600,
        ),
        subtitle: BodyText(
          rating,
          size: BodySize.small,
          color: AppColors.textSecondary,
        ),
        trailing: Icon(Icons.chevron_right, size: 20.r),
      ),
    );
  }
}
