import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/network/dio_error_mapper.dart';

final bookingRemoteDataSourceProvider = Provider<BookingRemoteDataSource>(
  (ref) => BookingRemoteDataSource(),
);

class BookingRemoteDataSource {
  BookingRemoteDataSource({Dio? dio}) : _dio = dio ?? DioClient().dio;

  final Dio _dio;

  Future<void> createBooking({
    required String artisanId,
    required List<int> serviceIds,
    required DateTime jobDateUtc,
    required String jobAddress,
    required double jobLatitude,
    required double jobLongitude,
    required double budgetMin,
    required double budgetMax,
    String? jobDescription,
  }) async {
    try {
      await _dio.post(
        '/bookings',
        data: {
          'artisan_id': artisanId,
          'service_ids': serviceIds,
          'service_id': serviceIds.first,
          if (jobDescription != null && jobDescription.trim().isNotEmpty)
            'job_description': jobDescription.trim(),
          'job_date': jobDateUtc.toIso8601String(),
          'job_address': jobAddress,
          'job_latitude': jobLatitude,
          'job_longitude': jobLongitude,
          'budget_min': budgetMin,
          'budget_max': budgetMax,
        },
      );
    } on DioException catch (e) {
      throw mapDioError(e, fallbackMessage: 'Failed to create booking');
    }
  }
}
