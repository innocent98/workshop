import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/text/text_widgets.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/inputs/otp_code_field.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/providers/password_reset_provider.dart';
import '../../../../core/network/api_exception.dart';

class ForgotPasswordOtpPage extends ConsumerStatefulWidget {
  final String email;

  const ForgotPasswordOtpPage({super.key, required this.email});

  @override
  ConsumerState<ForgotPasswordOtpPage> createState() =>
      _ForgotPasswordOtpPageState();
}

class _ForgotPasswordOtpPageState extends ConsumerState<ForgotPasswordOtpPage> {
  final _codeController = TextEditingController();

  Timer? _timer;
  int _countdown = 600; // 10 minutes as per API spec
  bool _canResend = false;
  bool _isLoading = false;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 0) {
        setState(() {
          _countdown--;
        });
      } else {
        setState(() {
          _canResend = true;
        });
        timer.cancel();
      }
    });
  }

  Future<void> _resendCode() async {
    setState(() => _isResending = true);

    try {
      await ref
          .read(passwordResetProvider.notifier)
          .sendResetCode(widget.email);

      if (mounted) {
        setState(() {
          _countdown = 600;
          _canResend = false;
        });
        _startCountdown();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reset code resent successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        String message = 'Something went wrong. Please try again.';
        if (e is ApiException) {
          message = e.message;
        } else if (e is NetworkException) {
          message = e.message;
        } else if (e is UnauthorizedException) {
          message = e.message;
        }

        debugPrint('Resend reset code error: $e');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  Future<void> _handleVerify() async {
    final code = _codeController.text;
    if (code.length == 6) {
      setState(() => _isLoading = true);

      try {
        await ref.read(passwordResetProvider.notifier).verifyCode(code);

        if (mounted) {
          context.push(
            AppRoutes.forgotPasswordNewPassword,
            extra: widget.email,
          );
        }
      } catch (e) {
        if (mounted) {
          String message = 'Something went wrong. Please try again.';
          if (e is ApiException) {
            message = e.message;
          } else if (e is NetworkException) {
            message = e.message;
          } else if (e is UnauthorizedException) {
            message = e.message;
          }

          debugPrint('Verify reset code error: $e');

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message), backgroundColor: AppColors.error),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOtpComplete = _codeController.text.length == OtpCodeField.length;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with Back button only
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Row(
                      children: [
                        Icon(
                          Icons.arrow_back_ios,
                          size: 18.r,
                          color: const Color(0xFFE2725B),
                        ),
                        SizedBox(width: 4.w),
                        BodyText(
                          'Back',
                          size: BodySize.medium,
                          color: AppColors.textPrimary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    HeaderText(
                      'Enter the Code from your Email',
                      size: HeaderSize.h3,
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                    SizedBox(height: 8.h),

                    // Subtitle
                    BodyText(
                      'We\'ve sent a code to your email — check your inbox!',
                      size: BodySize.medium,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                    SizedBox(height: 40.h),

                    OtpCodeField(
                      controller: _codeController,
                      // Enables Continue once the sixth digit is in.
                      onChanged: (_) => setState(() {}),
                    ),
                    SizedBox(height: 16.h),

                    // Resend Code / Countdown
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        BodyText(
                          'Didn\'t receive code? ',
                          size: BodySize.medium,
                          color: AppColors.textSecondary,
                        ),
                        if (_canResend)
                          GestureDetector(
                            onTap: _isResending ? null : _resendCode,
                            child: BodyText(
                              _isResending ? 'Resending...' : 'Resend',
                              size: BodySize.medium,
                              color: const Color(0xFFE2725B),
                              fontWeight: FontWeight.w500,
                            ),
                          )
                        else
                          BodyText(
                            '${(_countdown ~/ 60).toString().padLeft(2, '0')}:${(_countdown % 60).toString().padLeft(2, '0')}',
                            size: BodySize.medium,
                            color: const Color(0xFFE2725B), // Coral
                          ),
                      ],
                    ),
                    SizedBox(height: 32.h),
                  ],
                ),
              ),
            ),

            // Continue Button (Fixed at bottom)
            Padding(
              padding: EdgeInsets.all(20.w),
              child: PrimaryButton(
                label: _isLoading ? 'Verifying...' : 'Continue',
                onPressed: (_isLoading || !isOtpComplete)
                    ? null
                    : _handleVerify,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
