import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/services/auth_session_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/inputs/otp_code_field.dart';
import '../../../artisan_profile/presentation/providers/artisan_profile_provider.dart';
import '../../../auth/data/google_reauth.dart';
import '../../../client_profile/presentation/providers/client_profile_provider.dart';
import '../providers/profile_actions_provider.dart';

/// Two steps: prove who you are and name the new address, then enter the code
/// sent there. Pops with a message describing what changed.
class ChangeEmailPage extends ConsumerStatefulWidget {
  const ChangeEmailPage({
    super.key,
    required this.currentEmail,
    this.requestGoogleToken = requestFreshGoogleIdToken,
  });

  final String currentEmail;

  /// A fresh Firebase ID token, or null if the user backed out.
  final Future<String?> Function() requestGoogleToken;

  @override
  ConsumerState<ChangeEmailPage> createState() => _ChangeEmailPageState();
}

class _ChangeEmailPageState extends ConsumerState<ChangeEmailPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _codeController = TextEditingController();

  /// The address the current code went to; null on the first step.
  String? _sentTo;
  bool _isBusy = false;

  /// Set once the backend says this account has no password.
  bool _useGoogle = false;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _start() => setState(() {
    _isBusy = true;
    _error = null;
    _notice = null;
  });

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _error = message;
    });
  }

  Future<void> _sendCode({bool resend = false}) async {
    if (_isBusy) return;
    if (_sentTo == null && !_formKey.currentState!.validate()) return;
    final newEmail = _sentTo ?? _emailController.text.trim().toLowerCase();
    _start();

    try {
      String? googleToken;
      if (_useGoogle) {
        googleToken = await widget.requestGoogleToken();
        if (googleToken == null) {
          if (mounted) setState(() => _isBusy = false);
          return;
        }
      }
      final password = _passwordController.text;
      await ref
          .read(profileRemoteDataSourceProvider)
          .requestEmailChange(
            newEmail: newEmail,
            password: _useGoogle || password.isEmpty ? null : password,
            googleToken: googleToken,
          );
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _sentTo = newEmail;
        _codeController.clear();
        if (resend) {
          _notice = 'We sent a new code. Earlier codes no longer work.';
        }
      });
    } catch (e) {
      if (mounted &&
          !_useGoogle &&
          e is ApiException &&
          e.code == 'reauth_required') {
        setState(() {
          _isBusy = false;
          _useGoogle = true;
        });
        return;
      }
      _fail(
        isOfflineError(e)
            ? "You're offline. No code was sent and your email is unchanged."
            : userMessage(e),
      );
    }
  }

  Future<void> _confirm() async {
    if (_isBusy) return;
    if (_codeController.text.length != OtpCodeField.length) {
      setState(() => _error = 'Enter the 6-digit code.');
      return;
    }
    _start();

    // Read before the request: leaving the page must not lose the new token.
    final source = ref.read(profileRemoteDataSourceProvider);
    final auth = ref.read(authProvider.notifier);
    final user = ref.read(authProvider).value;
    final providers = ProviderScope.containerOf(context, listen: false);
    final code = _codeController.text;

    try {
      // The old token is revoked as soon as the server accepts the code.
      final result = await AuthSessionService.instance.replacingToken((
        session,
      ) async {
        final result = await source.confirmEmailChange(code);
        if (user != null) {
          await auth.updateUser(
            user.copyWith(email: result.email),
            token: result.token,
            session: session,
          );
        }
        return result;
      });
      providers.invalidate(clientProfileProvider);
      providers.invalidate(artisanProfileProvider);
      if (!mounted) return;
      Navigator.of(context).pop(
        result.googleSignInRemoved
            ? 'Email changed. Google sign-in with your old address is now off; '
                  'use your password.'
            : 'Email changed to ${result.email}',
      );
    } catch (e) {
      _fail(
        isOfflineError(e)
            ? "We lost the connection, so we can't tell whether your email "
                  'changed. If you are signed out, sign in with the new address.'
            : userMessage(e),
      );
    }
  }

  void _useAnotherAddress() => setState(() {
    _sentTo = null;
    _error = null;
    _notice = null;
    _codeController.clear();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Change email'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _sentTo == null ? _addressStep() : _codeStep(),
          ),
        ),
      ),
    );
  }

  List<Widget> _addressStep() => [
    _body('Current email: ${widget.currentEmail}'),
    SizedBox(height: 8.h),
    _body(
      "We'll send a 6-digit code to the new address. Nothing changes until "
      'you enter it, and your other devices will then be signed out.',
    ),
    SizedBox(height: 20.h),
    Form(
      key: _formKey,
      child: TextFormField(
        key: const Key('change_email_address'),
        controller: _emailController,
        enabled: !_isBusy,
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        autofillHints: const [AutofillHints.email],
        validator: (value) => Validators.email(value?.trim()),
        decoration: const InputDecoration(labelText: 'New email'),
      ),
    ),
    SizedBox(height: 16.h),
    if (_useGoogle)
      _body(
        "This account uses Google sign-in, so we'll ask you to confirm with "
        'Google. You will keep signing in with the same Google account.',
      )
    else
      TextField(
        key: const Key('change_email_password'),
        controller: _passwordController,
        enabled: !_isBusy,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: const [AutofillHints.password],
        decoration: const InputDecoration(
          labelText: 'Your password',
          helperText: 'Google account? Leave blank.',
        ),
      ),
    ..._messages(),
    SizedBox(height: 20.h),
    PrimaryButton(
      label: _useGoogle ? 'Confirm with Google' : 'Send code',
      isLoading: _isBusy,
      onPressed: _sendCode,
    ),
  ];

  List<Widget> _codeStep() => [
    _body('Enter the code we sent to $_sentTo.'),
    SizedBox(height: 20.h),
    OtpCodeField(controller: _codeController),
    ..._messages(),
    SizedBox(height: 20.h),
    PrimaryButton(
      label: 'Confirm email',
      isLoading: _isBusy,
      onPressed: _confirm,
    ),
    SizedBox(height: 8.h),
    TextButton(
      onPressed: _isBusy ? null : () => _sendCode(resend: true),
      child: const Text('Resend code'),
    ),
    TextButton(
      onPressed: _isBusy ? null : _useAnotherAddress,
      child: const Text('Use a different email'),
    ),
  ];

  List<Widget> _messages() => [
    if (_error != null || _notice != null) ...[
      SizedBox(height: 12.h),
      Semantics(
        liveRegion: true,
        child: Text(
          _error ?? _notice!,
          style: TextStyle(
            fontSize: 13.sp,
            color: _error != null ? AppColors.error : AppColors.textSecondary,
          ),
        ),
      ),
    ],
  ];

  Widget _body(String text) => Text(
    text,
    style: TextStyle(
      fontSize: 14.sp,
      color: AppColors.textSecondary,
      height: 1.4,
    ),
  );
}
