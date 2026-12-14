import 'dart:io';
import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import '../../../../core/constants/support_contact.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../models/requests/register_personal_info_request.dart';
import '../models/requests/register_password_request.dart';
import '../models/requests/send_otp_request.dart';
import '../models/requests/verify_otp_request.dart';
import '../models/requests/register_services_request.dart';
import '../models/requests/login_request.dart';
import '../models/requests/forgot_password_send_code_request.dart';
import '../models/requests/verify_code_request.dart';
import '../models/requests/reset_password_request.dart';
import '../models/responses/register_personal_info_response.dart';
import '../models/responses/register_password_response.dart';
import '../models/responses/send_otp_response.dart';
import '../models/responses/verify_otp_response.dart';
import '../models/responses/register_services_response.dart';
import '../models/responses/login_response.dart';
import '../models/responses/forgot_password_response.dart';
import '../models/responses/verify_code_response.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource({Dio? dio}) : _dio = dio ?? DioClient().dio;

  final Dio _dio;

  /// Shown when the backend has no account-deletion endpoint yet.
  static String get deletionUnavailableMessage =>
      'Account deletion is not available yet. Please contact support on '
      '${SupportContact.phoneDisplay} and we will delete your account for you.';

  /// Server-side failures carry operator text (e.g. a missing Firebase key).
  static const String googleUnavailableMessage =
      'Google sign-in is not available right now. Please sign in with your '
      'email and password.';

  Future<RegisterPersonalInfoResponse> registerPersonalInfo(
    RegisterPersonalInfoRequest request,
  ) async {
    try {
      final response = await _dio.post(
        '/auth/register/personal-info',
        data: request.toJson(),
      );
      return RegisterPersonalInfoResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<RegisterPasswordResponse> registerPassword(
    RegisterPasswordRequest request,
  ) async {
    try {
      final response = await _dio.post(
        '/auth/register/password',
        data: request.toJson(),
      );
      return RegisterPasswordResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<SendOtpResponse> sendOtp(SendOtpRequest request) async {
    try {
      final response = await _dio.post(
        '/auth/register/send-otp',
        data: request.toJson(),
      );
      return SendOtpResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<VerifyOtpResponse> verifyOtp(VerifyOtpRequest request) async {
    try {
      final response = await _dio.post(
        '/auth/register/verify-otp',
        data: request.toJson(),
      );
      return VerifyOtpResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<RegisterServicesResponse> registerServices(
    RegisterServicesRequest request,
  ) async {
    try {
      final response = await _dio.post(
        '/auth/register/services',
        data: request.toJson(),
      );
      return RegisterServicesResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// The last sign-up step. It must run even with no photo: the backend refuses
  /// to sign in an account that never reached it. Returns the picture URL, or
  /// an empty string when there is none.
  Future<String> completeProfile({
    required String userId,
    String? bio,
    File? imageFile,
  }) async {
    try {
      final formData = FormData.fromMap({
        'user_id': userId,
        if (bio != null && bio.isNotEmpty) 'bio': bio,
        if (imageFile != null)
          'profile_picture': await MultipartFile.fromFile(
            imageFile.path,
            filename: imageFile.path.split('/').last,
            contentType: MediaType('image', 'jpeg'),
          ),
      });

      final response = await _dio.post(
        '/auth/register/profile',
        data: formData,
      );
      final data = response.data as Map<String, dynamic>;
      final user = data['user'] as Map<String, dynamic>?;
      final profilePictureUrl = user?['profile_picture_url'] as String?;
      return profilePictureUrl ?? '';
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<LoginResponse> login(LoginRequest request) async {
    try {
      final response = await _dio.post('/auth/login', data: request.toJson());
      return LoginResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<LoginResponse> googleSignIn({
    required String googleToken,
    String? userType,
  }) async {
    try {
      final response = await _dio.post(
        '/auth/google',
        data: {
          'google_token': googleToken,
          if (userType != null && userType.isNotEmpty) 'user_type': userType,
        },
      );
      return LoginResponse.fromJson(response.data);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status != null && status >= 500) {
        throw ApiException(googleUnavailableMessage, status);
      }
      throw _handleError(e);
    }
  }

  Future<ForgotPasswordResponse> sendPasswordResetCode(
    ForgotPasswordSendCodeRequest request,
  ) async {
    try {
      final response = await _dio.post(
        '/auth/forgot-password/send-code',
        data: request.toJson(),
      );
      return ForgotPasswordResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<VerifyCodeResponse> verifyPasswordResetCode(
    VerifyCodeRequest request,
  ) async {
    try {
      final response = await _dio.post(
        '/auth/forgot-password/verify-code',
        data: request.toJson(),
      );
      return VerifyCodeResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> resetPassword(ResetPasswordRequest request) async {
    try {
      await _dio.post('/auth/forgot-password/reset', data: request.toJson());
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout');
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Permanently deletes the signed-in account (`DELETE /auth/me`, no body).
  /// Any 2xx counts as success (204 or 200 with JSON). 404/405/501 mean the
  /// backend does not offer deletion yet and are mapped to a support message.
  ///
  /// The backend requires re-authentication: [password] for accounts that have
  /// one, or a fresh Firebase [googleToken] for Google-only accounts. Without
  /// either it answers 400 `password_required` / `reauth_required`.
  Future<void> deleteAccount({String? password, String? googleToken}) async {
    final body = <String, dynamic>{
      if (password != null && password.isNotEmpty) 'password': password,
      if (googleToken != null && googleToken.isNotEmpty)
        'google_token': googleToken,
    };
    try {
      await _dio.delete('/auth/me', data: body.isEmpty ? null : body);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404 || status == 405 || status == 501) {
        throw ApiException(
          deletionUnavailableMessage,
          status,
          'account_deletion_unavailable',
        );
      }
      throw mapDioError(
        e,
        fallbackMessage: 'We could not delete your account. Please try again.',
      );
    }
  }

  Future<List<String>> fetchMyServices() async {
    try {
      final response = await _dio.get('/auth/me/services');
      final data = response.data as Map<String, dynamic>;
      final services = (data['services'] as List<dynamic>? ?? const <dynamic>[])
          .map((item) => item.toString())
          .toList();
      return services;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> updateMyServices(List<String> services) async {
    try {
      await _dio.put('/auth/me/services', data: {'services': services});
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Exception _handleError(DioException error) {
    // print('DioException caught: ${error.error}, ${error.message}, type: ${error.type}, response: ${error.response?.data}');
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return NetworkException('Connection timeout. Please try again.');
    }

    if (error.type == DioExceptionType.connectionError) {
      return NetworkException();
    }

    // If we have a response from the server (e.g., 400, 401, 429, 500 errors)
    if (error.response != null) {
      final statusCode = error.response!.statusCode;
      final data = error.response!.data;

      String message = 'An error occurred. Please try again.';

      if (data is String) {
        message = data;
      } else if (data is Map<String, dynamic>) {
        // Check if detail is a List (validation errors from FastAPI/Pydantic)
        if (data['detail'] is List && (data['detail'] as List).isNotEmpty) {
          final firstError = (data['detail'] as List).first;
          if (firstError is Map<String, dynamic> && firstError['msg'] != null) {
            message = firstError['msg'] as String;
          }
        } else {
          // Standard error message handling
          message =
              data['message'] as String? ??
              data['detail'] as String? ??
              data['error'] as String? ??
              message;
        }
      }

      if (statusCode == 401) {
        return UnauthorizedException(message);
      }

      return ApiException(message, statusCode);
    }

    // If we have an error but no response (e.g., parsing error, unknown error)
    if (error.error != null) {
      final data = error.error;

      if (data is String) {
        return ApiException(data);
      }

      String message = 'An error occurred. Please try again.';
      if (data is Map<String, dynamic>) {
        message =
            data['detail'] as String? ?? data['message'] as String? ?? message;
      } else {
        // For other types (exceptions, objects), convert to string
        message = data.toString();
      }

      return ApiException(message);
    }

    return NetworkException();
  }
}
