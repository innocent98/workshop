import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/text/text_widgets.dart';

class ArtisanUnavailableNotice extends StatelessWidget {
  const ArtisanUnavailableNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Row(
        children: [
          Icon(Icons.schedule, size: 18.r, color: AppColors.warning),
          SizedBox(width: 8.w),
          const Expanded(
            child: BodyText(
              "This artisan isn't taking new bookings right now.",
              size: BodySize.small,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
