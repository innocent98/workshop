import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/text/text_widgets.dart';

/// Offered once, right after an artisan finishes sign-up. Verification is
/// optional: skipping and leaving the identity screen both carry on.
class VerificationOfferPage extends StatelessWidget {
  const VerificationOfferPage({super.key});

  void _continue(BuildContext context) {
    context.go(
      AppRoutes.locationGate,
      extra: {'scope': 'artisan', 'nextRoute': AppRoutes.artisanHome},
    );
  }

  Future<void> _verify(BuildContext context) async {
    await context.push(AppRoutes.verifyIdentity);
    if (context.mounted) _continue(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Scrolls so large text never pushes the buttons off screen.
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 72.r,
                          color: AppColors.primary,
                        ),
                        SizedBox(height: 24.h),
                        HeaderText(
                          'Get your verified badge',
                          size: HeaderSize.h3,
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 12.h),
                        BodyText(
                          'Verify your identity with your NIN and a quick live '
                          'selfie so clients can book you with more confidence.',
                          size: BodySize.medium,
                          color: AppColors.textSecondary,
                          textAlign: TextAlign.center,
                          height: 1.4,
                        ),
                        SizedBox(height: 12.h),
                        BodyText(
                          'This is optional. You can take jobs without it and '
                          'verify later from your profile.',
                          size: BodySize.small,
                          color: AppColors.textSecondary,
                          textAlign: TextAlign.center,
                          height: 1.4,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              PrimaryButton(
                label: 'Verify now',
                onPressed: () => _verify(context),
              ),
              SizedBox(height: 8.h),
              TextButton(
                onPressed: () => _continue(context),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Skip for now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
