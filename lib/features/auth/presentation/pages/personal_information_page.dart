import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/text/text_widgets.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/indicators/step_progress_indicator.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/providers/registration_provider.dart';
import '../../../../core/network/api_exception.dart';
import '../../../onboarding/presentation/pages/user_type_selection_page.dart';

class PersonalInformationPage extends ConsumerStatefulWidget {
  final UserType userType;

  const PersonalInformationPage({super.key, required this.userType});

  @override
  ConsumerState<PersonalInformationPage> createState() =>
      _PersonalInformationPageState();
}

class _PersonalInformationPageState
    extends ConsumerState<PersonalInformationPage> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleContinue() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        final userType = widget.userType == UserType.artisan
            ? 'artisan'
            : 'client';
        await ref
            .read(registrationProvider.notifier)
            .registerPersonalInfo(
              fullName: _fullNameController.text.trim(),
              email: _emailController.text.trim(),
              phoneNumber: _phoneController.text.trim(),
              userType: userType,
            );

        if (mounted) {
          context.push(AppRoutes.password, extra: widget.userType);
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

          debugPrint('Save personal information error: $e');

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
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with Back button and Progress
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Back Button
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Row(
                      children: [
                        Icon(
                          Icons.arrow_back_ios,
                          size: 18.r,
                          color: const Color(0xFFFF6B6B),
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

                  // Progress Indicator
                  const StepProgressIndicator(totalSteps: 4, currentStep: 1),
                ],
              ),
            ),

            // The footer sits at the bottom when there is room and scrolls with
            // the form when the keyboard takes it, so it never covers a field.
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // SizedBox(height: 20.h),

                                // Title
                                HeaderText(
                                  'Personal Information',
                                  size: HeaderSize.h3,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                                SizedBox(height: 8.h),

                                // Subtitle
                                BodyText(
                                  'Fill in your details to complete your profile.',
                                  size: BodySize.medium,
                                  color: AppColors.textSecondary,
                                ),
                                SizedBox(height: 32.h),

                                // Full Name Field
                                AppTextField(
                                  controller: _fullNameController,
                                  label: 'Full Name',
                                  hintText: 'Jason Ndak',
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter your full name';
                                    }
                                    return null;
                                  },
                                ),
                                SizedBox(height: 16.h),

                                // Email Field
                                AppTextField(
                                  controller: _emailController,
                                  label: 'Email',
                                  hintText: 'jason.woodwork@gmail.com',
                                  keyboardType: TextInputType.emailAddress,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter your email';
                                    }
                                    if (!value.contains('@')) {
                                      return 'Please enter a valid email';
                                    }
                                    return null;
                                  },
                                ),
                                SizedBox(height: 16.h),

                                // Phone Number Field
                                AppTextField(
                                  controller: _phoneController,
                                  label: 'Phone Number',
                                  hintText: '0801 234 5678',
                                  keyboardType: TextInputType.phone,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter your phone number';
                                    }
                                    return null;
                                  },
                                ),
                                SizedBox(height: 32.h),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        Padding(
                          padding: EdgeInsets.all(20.w),
                          child: Column(
                            children: [
                              PrimaryButton(
                                label: _isLoading ? 'Loading...' : 'Continue',
                                onPressed: _isLoading ? () {} : _handleContinue,
                              ),
                              SizedBox(height: 16.h),

                              // Login Link
                              Wrap(
                                alignment: WrapAlignment.center,
                                children: [
                                  BodyText(
                                    'Already have an account? ',
                                    size: BodySize.medium,
                                    color: AppColors.textSecondary,
                                  ),
                                  GestureDetector(
                                    onTap: () => context.push(AppRoutes.login),
                                    child: BodyText(
                                      'Login',
                                      size: BodySize.medium,
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
