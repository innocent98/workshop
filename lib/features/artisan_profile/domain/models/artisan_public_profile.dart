import '../../../../core/utils/money_format.dart';

/// Domain model for public artisan profile data
class ArtisanPublicProfile {
  final String id;
  final String fullName;
  final String? bio;
  final String? locationAddress;
  final double? hourlyRateMin;
  final double? hourlyRateMax;
  final int? yearsOfExperience;
  final String? specialization;
  final double averageRating;
  final int totalRatings;
  final int totalJobsCompleted;

  /// Average minutes to accept a booking; null until the first accepted one.
  final int? responseTimeAvgMinutes;

  /// False while the artisan is busy or offline and cannot be booked.
  final bool isAvailable;

  const ArtisanPublicProfile({
    required this.id,
    required this.fullName,
    this.bio,
    this.locationAddress,
    this.hourlyRateMin,
    this.hourlyRateMax,
    this.yearsOfExperience,
    this.specialization,
    required this.averageRating,
    required this.totalRatings,
    required this.totalJobsCompleted,
    this.responseTimeAvgMinutes,
    this.isAvailable = true,
  });

  String get hourlyRateRange {
    if (hourlyRateMin == null || hourlyRateMax == null) {
      return 'Not specified';
    }
    return '${formatNairaRange(hourlyRateMin!, hourlyRateMax!)}/hr';
  }
}
