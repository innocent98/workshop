import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/utils/address_text.dart';
import '../../../../core/widgets/text/text_widgets.dart';
import '../../../client_profile/presentation/providers/client_profile_provider.dart';
import '../../../search/presentation/providers/service_location_provider.dart';

/// The required job address, prefilled from the customer's chosen or saved
/// address until they type their own.
class JobAddressField extends ConsumerStatefulWidget {
  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  const JobAddressField({
    super.key,
    required this.controller,
    this.errorText,
    this.onChanged,
  });

  @override
  ConsumerState<JobAddressField> createState() => _JobAddressFieldState();
}

class _JobAddressFieldState extends ConsumerState<JobAddressField> {
  bool _typed = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      clientProfileProvider,
      (_, _) => _prefill(),
      fireImmediately: true,
    );
  }

  void _prefill() {
    if (_typed || widget.controller.text.isNotEmpty) return;
    final address = usableAddress(
      ref.read(serviceLocationOverrideProvider)?.address ??
          ref.read(clientProfileProvider).asData?.value.locationAddress,
    );
    if (address.isNotEmpty) widget.controller.text = address;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BodyText(
          'Job address',
          size: BodySize.medium,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: 2.h),
        const BodyText(
          'Where the artisan should come',
          size: BodySize.small,
          color: AppColors.textSecondary,
        ),
        SizedBox(height: AppSizes.spacingSmall),
        TextField(
          key: const Key('job_address_field'),
          controller: widget.controller,
          onChanged: (value) {
            _typed = true;
            widget.onChanged?.call(value);
          },
          minLines: 1,
          maxLines: 3,
          maxLength: 500,
          textCapitalization: TextCapitalization.words,
          keyboardType: TextInputType.streetAddress,
          autofillHints: const [AutofillHints.fullStreetAddress],
          style: TextStyle(
            fontSize: AppSizes.bodySmall,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: 'House number, street and area',
            errorText: widget.errorText,
            counterText: '',
          ),
        ),
      ],
    );
  }
}
