import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../domain/dispute_rules.dart';

/// Asks the client why they want a refund. Pops with the trimmed reason
/// (10-500 characters, same as the backend), or null when cancelled.
class RequestRefundDialog extends StatefulWidget {
  const RequestRefundDialog({super.key});

  @override
  State<RequestRefundDialog> createState() => _RequestRefundDialogState();
}

class _RequestRefundDialogState extends State<RequestRefundDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final error = validateDisputeReason(_controller.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Request a refund'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Our team reviews every request. It is not instant and not '
              'guaranteed: we may refund you or pay the artisan.\n\n'
              'While we review, the job stops and your payment stays held. '
              'You cannot withdraw the request here, and the artisan will see '
              'your reason.',
              style: TextStyle(fontSize: 13.sp),
            ),
            SizedBox(height: 12.h),
            TextField(
              key: const Key('refund_reason_field'),
              controller: _controller,
              minLines: 3,
              maxLines: 5,
              maxLength: kDisputeReasonMaxLength,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'e.g. The artisan has not turned up',
                errorText: _error,
                errorMaxLines: 2,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Keep booking'),
        ),
        FilledButton(
          key: const Key('refund_submit'),
          onPressed: _submit,
          child: const Text('Send request'),
        ),
      ],
    );
  }
}
