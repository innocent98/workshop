import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/text/text_widgets.dart';
import '../../../search_result/presentation/pick_service_location.dart';

/// Tells the customer a list follows the location they chose, and lets them
/// change it.
class ChosenLocationLine extends ConsumerWidget {
  const ChosenLocationLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return InkWell(
      onTap: () => pickServiceLocation(context, ref),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSizes.spacing,
          vertical: 8.h,
        ),
        child: Row(
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 16.r,
              color: AppColors.textSecondary,
            ),
            SizedBox(width: 4.w),
            Expanded(
              child: BodyText(
                'Near ${watchServiceLocationLabel(ref)}',
                size: BodySize.small,
                color: AppColors.textSecondary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const BodyText(
              'Change',
              size: BodySize.small,
              color: AppColors.primary,
              fontWeight: FontWeight.w500,
            ),
          ],
        ),
      ),
    );
  }
}
