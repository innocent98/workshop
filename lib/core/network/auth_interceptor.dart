import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../services/token_storage_service.dart';
import '../services/auth_session_service.dart';
import 'api_exception.dart';
import 'dio_error_mapper.dart';

class AuthInterceptor extends Interceptor {
  final TokenStorageService _tokenStorage = TokenStorageService();
  static const _nonCritical401Paths = <String>[
    '/notifications/devices/register',
    '/notifications/devices/unregister',
    // A 401 here means bad credentials (or a deleted account), not an expired
    // session. Treating it as a forced logout rebuilt the login route and wiped
    // the error snackbar, so the user saw no feedback at all.
    '/auth/login',
    '/auth/google',
  ];

  /// Requests that answer with a replacement token. They must not wait for the
  /// replacement they are part of.
  static const _tokenReplacingPaths = <String>[
    '/auth/change-password',
    '/auth/me/email/change-confirm',
  ];
  static const _authFailureHints = <String>[
    'not authenticated',
    'not authorized',
    'invalid token',
    'credentials',
  ];

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _tokenStorage.getToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  /// True when the request went out with a token that has since been replaced
  /// (an email change revokes the old one), so its refusal says nothing about
  /// the current session.
  Future<bool> _sentReplacedToken(RequestOptions options) async {
    final sent = options.headers['Authorization'];
    if (sent == null) return false;
    try {
      if (!_tokenReplacingPaths.any(options.path.contains)) {
        await AuthSessionService.instance.tokenSettled;
      }
      final current = await _tokenStorage.getToken();
      return current != null && current.isNotEmpty && sent != 'Bearer $current';
    } catch (e) {
      // The handler must still be called, or the request never completes.
      debugPrint('Could not read the stored token: $e');
      return false;
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final requestPath = err.requestOptions.path;

    String errorMessage = 'Unauthorized. Please login again.';
    // `detail` may be a string or a `{code, message}` object (e.g. the account
    // deletion errors); a blind `as String?` cast here used to throw and hide
    // the real reason behind a generic message.
    errorMessage = parseErrorBody(err.response?.data)?.message ?? errorMessage;

    final shouldPreserveToken = _nonCritical401Paths.any(requestPath.contains);
    final lowerMessage = errorMessage.toLowerCase();
    final looksLikeAuthFailure = _authFailureHints.any(lowerMessage.contains);
    final shouldForceLogout =
        !shouldPreserveToken &&
        (statusCode == 401 || (statusCode == 403 && looksLikeAuthFailure));

    if (shouldForceLogout && !await _sentReplacedToken(err.requestOptions)) {
      unawaited(AuthSessionService.instance.forceLogout(errorMessage));
      handler.reject(
        DioException(
          requestOptions: err.requestOptions,
          error: UnauthorizedException(errorMessage),
        ),
      );
      return;
    }

    if (statusCode == 401) {
      handler.reject(
        DioException(
          requestOptions: err.requestOptions,
          error: UnauthorizedException(errorMessage),
        ),
      );
      return;
    }

    handler.next(err);
  }
}
