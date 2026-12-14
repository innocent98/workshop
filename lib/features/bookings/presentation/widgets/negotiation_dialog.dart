import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/utils/money_format.dart';
import '../../domain/models/artisan_booking.dart';
import '../providers/artisan_bookings_provider.dart';

/// Shown when the artisan taps Accept while their offer is still unanswered.
const String awaitingClientOfferMessage =
    'Waiting for the client to answer your price offer.';

class NegotiationInput {
  final double amount;
  final String condition;

  const NegotiationInput({required this.amount, required this.condition});
}

/// Asks the artisan for a price; null when they cancel.
Future<NegotiationInput?> showNegotiationDialog(
  BuildContext context,
  ArtisanBooking booking,
) => showDialog<NegotiationInput>(
  context: context,
  builder: (_) => _NegotiationDialog(booking: booking),
);

/// Asks for a price and sends it to the client. For the lists, which have no
/// action runner of their own.
Future<void> negotiatePrice(
  BuildContext context,
  WidgetRef ref,
  ArtisanBooking booking,
) async {
  final input = await showNegotiationDialog(context, booking);
  if (input == null || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref
        .read(artisanBookingsProvider.notifier)
        .negotiateBooking(
          bookingId: booking.id,
          negotiatedAmount: input.amount,
          negotiationCondition: input.condition,
        );
    messenger.showSnackBar(
      const SnackBar(content: Text('Negotiation sent to client')),
    );
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(userMessage(e))));
  }
}

class _NegotiationDialog extends StatefulWidget {
  const _NegotiationDialog({required this.booking});

  final ArtisanBooking booking;

  @override
  State<_NegotiationDialog> createState() => _NegotiationDialogState();
}

class _NegotiationDialogState extends State<_NegotiationDialog> {
  late final TextEditingController _amountController;
  late final TextEditingController _conditionController;
  String? _error;

  @override
  void initState() {
    super.initState();
    final booking = widget.booking;
    final suggestion =
        booking.negotiatedAmount ??
        (booking.hasBudget
            ? (booking.budgetMin + booking.budgetMax) / 2
            : null);
    _amountController = TextEditingController(
      text: suggestion?.toStringAsFixed(0) ?? '',
    );
    _conditionController = TextEditingController(
      text: booking.negotiationCondition ?? '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _conditionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final rounds =
        'Rounds: Artisan ${booking.artisanNegotiationRoundsUsed}/2 • Client ${booking.clientNegotiationRoundsUsed}/2';
    return AlertDialog(
      title: const Text('Negotiate Price'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      content: SingleChildScrollView(
        child: SizedBox(
          width: MediaQuery.of(context).size.width * 0.86,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                booking.hasBudget
                    ? 'Client range: ${formatNairaRange(booking.budgetMin, booking.budgetMax)}'
                    : 'The client gave no budget. Propose your price; you can '
                          'accept once they agree.',
              ),
              SizedBox(height: 6.h),
              Text(rounds, style: TextStyle(fontSize: 11.sp)),
              SizedBox(height: 8.h),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Negotiated amount',
                  prefixText: '₦ ',
                ),
              ),
              SizedBox(height: 8.h),
              TextField(
                controller: _conditionController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Condition for bargaining',
                  hintText: 'Explain why this amount is needed',
                ),
              ),
              if (_error != null) ...[
                SizedBox(height: 8.h),
                Text(
                  _error!,
                  style: TextStyle(fontSize: 11.sp, color: AppColors.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final amount = double.tryParse(_amountController.text.trim());
            final condition = _conditionController.text.trim();
            if (amount == null || amount <= 0) {
              setState(() => _error = 'Enter a valid amount');
              return;
            }
            if (condition.length < 5) {
              setState(
                () => _error = 'Condition should be at least 5 characters',
              );
              return;
            }
            Navigator.pop(
              context,
              NegotiationInput(amount: amount, condition: condition),
            );
          },
          child: const Text('Send'),
        ),
      ],
    );
  }
}
