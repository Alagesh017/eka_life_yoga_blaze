/// Daily step aggregate from the platform health layer or sensor fallback.
class DailyStepData {
  final DateTime date;
  final int steps;
  final double? distanceMeters;
  final bool distanceIsEstimated;
  final String source;
  final DateTime updatedAt;

  const DailyStepData({
    required this.date,
    required this.steps,
    this.distanceMeters,
    this.distanceIsEstimated = false,
    required this.source,
    required this.updatedAt,
  });

  double get distanceKm =>
      distanceMeters != null ? distanceMeters! / 1000.0 : 0;

  DailyStepData copyWith({
    DateTime? date,
    int? steps,
    double? distanceMeters,
    bool? distanceIsEstimated,
    String? source,
    DateTime? updatedAt,
  }) {
    return DailyStepData(
      date: date ?? this.date,
      steps: steps ?? this.steps,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      distanceIsEstimated: distanceIsEstimated ?? this.distanceIsEstimated,
      source: source ?? this.source,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}