import 'package:dio/dio.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../models/client_profile_response_model.dart';

class ClientProfileRemoteDataSource {
  ClientProfileRemoteDataSource({Dio? dio}) : _dio = dio ?? DioClient().dio;

  final Dio _dio;

  /// A null [phoneNumber] leaves the number as it is; an empty [bio] clears it.
  Future<ClientProfileResponseModel> updateMyDetails({
    required String fullName,
    String? phoneNumber,
    required String bio,
  }) async {
    try {
      final response = await _dio.put(
        '/profiles/customers/me',
        data: {'full_name': fullName, 'phone_number': ?phoneNumber, 'bio': bio},
      );
      return ClientProfileResponseModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  Future<ClientProfileResponseModel> fetchMyProfile() async {
    final response = await _dio.get('/profiles/customers/me');
    return ClientProfileResponseModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<ClientProfileResponseModel> updateMyLocation({
    required double latitude,
    required double longitude,
    String? address,
  }) async {
    final response = await _dio.put(
      '/profiles/customers/me',
      data: {
        'location': {
          'latitude': latitude,
          'longitude': longitude,
          if (address != null && address.trim().isNotEmpty) 'address': address,
        },
      },
    );
    return ClientProfileResponseModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
