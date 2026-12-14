/// The part of the day a customer usually wants visits, and the slot the
/// schedule form starts on for it.
enum PreferredTime {
  morning('Morning', '09:00 AM'),
  afternoon('Afternoon', '01:00 PM'),
  evening('Evening', '05:00 PM');

  const PreferredTime(this.label, this.slot);

  final String label;
  final String slot;
}

/// What a customer told us at sign-up, used to prefill the booking forms.
class BookingPreferences {
  final double? budgetMin;
  final double? budgetMax;
  final PreferredTime? time;

  const BookingPreferences({this.budgetMin, this.budgetMax, this.time});

  bool get isEmpty => budgetMin == null && budgetMax == null && time == null;

  Map<String, dynamic> toJson() => {
    'budget_min': budgetMin,
    'budget_max': budgetMax,
    'time': time?.name,
  };

  factory BookingPreferences.fromJson(Map<String, dynamic> json) =>
      BookingPreferences(
        budgetMin: (json['budget_min'] as num?)?.toDouble(),
        budgetMax: (json['budget_max'] as num?)?.toDouble(),
        time: PreferredTime.values.asNameMap()[json['time']],
      );
}
