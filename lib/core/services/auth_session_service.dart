import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'token_storage_service.dart';

class AuthSessionService {
  AuthSessionService._();
  static final AuthSessionService instance = AuthSessionService._();

  static const String _userKey = 'user_data';
  static const String _registrationDraftKey = 'registration_draft';

  final TokenStorageService _tokenStorage = TokenStorageService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  final StreamController<String> _forcedLogoutController =
      StreamController<String>.broadcast();

  bool _isHandling = false;

  Stream<String> get forcedLogoutStream => _forcedLogoutController.stream;

  Future<void>? _tokenReplacement;

  /// Completes once a token replacement in progress is over.
  Future<void> get tokenSettled => _tokenReplacement ?? Future<void>.value();

  /// Runs [action], which gets a replacement token from the server and stores
  /// it. The old token stops working before the new one arrives, so a refusal
  /// of another request is only judged once this is done.
  Future<T> replacingToken<T>(Future<T> Function() action) async {
    final done = Completer<void>();
    _tokenReplacement = done.future;
    try {
      return await action();
    } finally {
      _tokenReplacement = null;
      done.complete();
    }
  }

  Future<void> forceLogout(String reason) async {
    if (_isHandling) return;
    _isHandling = true;
    try {
      await _tokenStorage.deleteToken();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_userKey);
      await _secureStorage.delete(key: _registrationDraftKey);
      _forcedLogoutController.add(reason);
    } finally {
      _isHandling = false;
    }
  }
}
