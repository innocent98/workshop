import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../constants/app_colors.dart';
import '../text/text_widgets.dart';

/// The one verified-artisan mark used across the app so it always reads the
/// same colour (success green).
class VerifiedBadge extends StatelessWidget {
  final double size;

  const VerifiedBadge({super.key, this.size = 14});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Verified',
      child: Icon(Icons.verified, size: size.r, color: AppColors.success),
    );
  }
}

/// The artisan's own "Verified Pro" status, shown on their screens.
class VerifiedProBadge extends StatelessWidget {
  const VerifiedProBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Verified Pro',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.verified, size: 14.r, color: AppColors.success),
            SizedBox(width: 4.w),
            const BodyText(
              'Verified Pro',
              size: BodySize.small,
              color: AppColors.success,
              fontWeight: FontWeight.w600,
            ),
          ],
        ),
      ),
    );
  }
}
