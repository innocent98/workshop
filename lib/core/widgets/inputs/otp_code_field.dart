import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../constants/app_colors.dart';

/// A six-digit code drawn as six boxes but typed into one hidden field.
///
/// One field per box loses digits: typing, pasting or autofill can outrun the
/// focus hopping between them.
class OtpCodeField extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  static const int length = 6;

  const OtpCodeField({super.key, required this.controller, this.onChanged});

  @override
  State<OtpCodeField> createState() => _OtpCodeFieldState();
}

class _OtpCodeFieldState extends State<OtpCodeField> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_rebuild);
    widget.controller.addListener(_rebuild);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_rebuild);
    _focusNode.dispose();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final code = widget.controller.text;
    final activeIndex = code.length.clamp(0, OtpCodeField.length - 1);

    return Stack(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(OtpCodeField.length, (index) {
            final filled = index < code.length;
            final active = _focusNode.hasFocus && index == activeIndex;
            return Container(
              key: Key('otp_box_$index'),
              width: 48.w,
              height: 56.h,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: filled || active
                    ? const Color(0xFFE0F2F1)
                    : const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                filled ? code[index] : '',
                style: TextStyle(
                  fontSize: 24.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            );
          }),
        ),
        // Invisible, but on top: it takes the taps, the keyboard and paste.
        Positioned.fill(
          child: TextField(
            controller: widget.controller,
            focusNode: _focusNode,
            autofocus: true,
            showCursor: false,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(OtpCodeField.length),
            ],
            expands: true,
            maxLines: null,
            style: const TextStyle(color: Colors.transparent, fontSize: 1),
            decoration: const InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
            ),
            onChanged: widget.onChanged,
            // Digits are only ever added or removed at the end.
            onTap: () => widget.controller.selection = TextSelection.collapsed(
              offset: widget.controller.text.length,
            ),
          ),
        ),
      ],
    );
  }
}
