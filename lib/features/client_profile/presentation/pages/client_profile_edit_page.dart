import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../domain/models/client_profile.dart';
import '../providers/client_profile_provider.dart';

/// Name, phone and bio for a client account. Email has its own verified flow.
class ClientProfileEditPage extends ConsumerStatefulWidget {
  const ClientProfileEditPage({super.key, required this.profile});

  final ClientProfile profile;

  @override
  ConsumerState<ClientProfileEditPage> createState() =>
      _ClientProfileEditPageState();
}

class _ClientProfileEditPageState extends ConsumerState<ClientProfileEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final bool _hasNumber = !Validators.isPlaceholderPhone(
    widget.profile.phoneNumber,
  );
  late final _nameController = TextEditingController(
    text: widget.profile.fullName,
  );
  late final _phoneController = TextEditingController(
    text: _hasNumber ? widget.profile.phoneNumber : '',
  );
  late final _bioController = TextEditingController(
    text: widget.profile.bio ?? '',
  );
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });

    final phone = _phoneController.text.trim();
    try {
      final saved = await ref
          .read(clientProfileRemoteDataSourceProvider)
          .updateMyDetails(
            fullName: _nameController.text.trim(),
            phoneNumber: phone.isEmpty ? null : phone,
            bio: _bioController.text.trim(),
          );
      final user = ref.read(authProvider).value;
      if (user != null) {
        await ref
            .read(authProvider.notifier)
            .updateUser(
              user.copyWith(
                fullName: saved.fullName,
                phoneNumber: saved.phoneNumber,
                bio: saved.bio ?? '',
              ),
            );
      }
      ref.invalidate(clientProfileProvider);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = isOfflineError(e)
            ? "You're offline. Your changes weren't saved."
            : "Your changes weren't saved. ${userMessage(e)}";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Edit Profile'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16.r),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _field(
                  'Full name',
                  _nameController,
                  key: const Key('profile_full_name'),
                  validator: Validators.fullName,
                  capitalization: TextCapitalization.words,
                ),
                _field(
                  'Phone number',
                  _phoneController,
                  key: const Key('profile_phone'),
                  keyboard: TextInputType.phone,
                  validator: (value) =>
                      Validators.editablePhone(value, hasNumber: _hasNumber),
                ),
                _field(
                  'Bio',
                  _bioController,
                  key: const Key('profile_bio'),
                  maxLines: 4,
                  maxLength: 1000,
                  capitalization: TextCapitalization.sentences,
                ),
                if (_error != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: TextStyle(fontSize: 13.sp, color: AppColors.error),
                    ),
                  ),
                  SizedBox(height: 12.h),
                ],
                PrimaryButton(
                  label: 'Save changes',
                  isLoading: _isSaving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    required Key key,
    String? Function(String?)? validator,
    TextInputType? keyboard,
    TextCapitalization capitalization = TextCapitalization.none,
    int maxLines = 1,
    int? maxLength,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: TextFormField(
        key: key,
        controller: controller,
        validator: validator,
        keyboardType: keyboard,
        textCapitalization: capitalization,
        maxLines: maxLines,
        maxLength: maxLength,
        enabled: !_isSaving,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
