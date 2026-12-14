class Validators {
  Validators._();

  static String? required(String? value, [String? fieldName]) {
    if (value == null || value.trim().isEmpty) {
      return '${fieldName ?? 'This field'} is required';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }

    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    return null;
  }

  static String? fullName(String? value) {
    if (value == null || value.trim().length < 2) {
      return 'Enter your full name';
    }
    return null;
  }

  /// Phone on a profile edit. Blank is allowed only while the account has no
  /// number yet (see [isPlaceholderPhone]).
  static String? editablePhone(String? value, {required bool hasNumber}) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) return hasNumber ? 'Phone number is required' : null;
    final digits = RegExp(r'\d').allMatches(phone).length;
    if (!RegExp(r'^\+?[\d ()-]+$').hasMatch(phone) ||
        digits < 10 ||
        phone.length > 20) {
      return 'Please enter a valid phone number';
    }
    return null;
  }

  /// Accounts created with Google hold a generated stand-in until the user
  /// adds a number. It must never be shown to them.
  static bool isPlaceholderPhone(String? phone) =>
      phone != null && RegExp(r'^g[0-9a-f]{10}$').hasMatch(phone);

  static String? phone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Phone number is required';
    }

    final phoneRegex = RegExp(r'^\+?[\d\s-]{10,}$');
    if (!phoneRegex.hasMatch(value)) {
      return 'Please enter a valid phone number';
    }
    return null;
  }
}
