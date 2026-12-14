import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/text/text_widgets.dart';
import '../../../artisan_profile/presentation/providers/report_review_provider.dart';
import '../../data/booking_preferences_store.dart';
import '../../domain/booking_preferences.dart';

/// Optional last step of customer sign-up.
class BookingPreferencesPage extends ConsumerStatefulWidget {
  const BookingPreferencesPage({super.key});

  @override
  ConsumerState<BookingPreferencesPage> createState() =>
      _BookingPreferencesPageState();
}

class _BookingPreferencesPageState
    extends ConsumerState<BookingPreferencesPage> {
  final _minController = TextEditingController();
  final _maxController = TextEditingController();
  PreferredTime? _time;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  double? _amount(TextEditingController controller) =>
      double.tryParse(controller.text.replaceAll(',', '').trim());

  String? _budgetError(double? min, double? max) {
    final empty =
        _minController.text.trim().isEmpty &&
        _maxController.text.trim().isEmpty;
    if (empty) return null;
    if (min == null || max == null || min <= 0) {
      return 'Enter both amounts, or leave both empty';
    }
    if (max < min) return 'The maximum must be at least the minimum';
    return null;
  }

  Future<void> _save() async {
    final min = _amount(_minController);
    final max = _amount(_maxController);
    final error = _budgetError(min, max);
    setState(() => _error = error);
    if (error != null) return;

    final preferences = BookingPreferences(
      budgetMin: min,
      budgetMax: max,
      time: _time,
    );
    final userId = ref.read(currentUserIdProvider);
    if (userId != null && !preferences.isEmpty) {
      setState(() => _saving = true);
      try {
        await ref
            .read(bookingPreferencesStoreProvider)
            .save(userId, preferences);
      } catch (e) {
        debugPrint('Could not save booking preferences: $e');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Couldn't save that. You can still set it per job."),
          ),
        );
      }
    }
    _continue();
  }

  void _continue() {
    if (mounted) context.go(AppRoutes.clientHome);
  }

  Widget _amountField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9,]'))],
      decoration: InputDecoration(
        labelText: label,
        prefixText: '₦ ',
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(24.r),
          children: [
            const BodyText(
              'How do you like to book?',
              size: BodySize.large,
              fontWeight: FontWeight.w600,
            ),
            SizedBox(height: 8.h),
            const BodyText(
              "Optional. We'll fill these in when you book, and you can change "
              'them on every job. Saved on this phone only.',
              size: BodySize.small,
              color: AppColors.textSecondary,
            ),
            SizedBox(height: 24.h),
            const BodyText(
              'Usual budget',
              size: BodySize.medium,
              fontWeight: FontWeight.w600,
            ),
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(child: _amountField('Minimum', _minController)),
                SizedBox(width: 12.w),
                Expanded(child: _amountField('Maximum', _maxController)),
              ],
            ),
            if (_error != null) ...[
              SizedBox(height: 8.h),
              BodyText(_error!, size: BodySize.small, color: AppColors.error),
            ],
            SizedBox(height: 24.h),
            const BodyText(
              'Best time for visits',
              size: BodySize.medium,
              fontWeight: FontWeight.w600,
            ),
            SizedBox(height: 12.h),
            Wrap(
              spacing: 8.w,
              children: [
                for (final time in PreferredTime.values)
                  ChoiceChip(
                    label: Text(time.label),
                    selected: _time == time,
                    onSelected: (selected) =>
                        setState(() => _time = selected ? time : null),
                  ),
              ],
            ),
            SizedBox(height: 32.h),
            PrimaryButton(
              label: 'Save and continue',
              onPressed: _save,
              isLoading: _saving,
            ),
            TextButton(
              onPressed: _saving ? null : _continue,
              child: const Text('Skip for now'),
            ),
          ],
        ),
      ),
    );
  }
}
