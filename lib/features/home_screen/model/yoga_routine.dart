class YogaRoutine {
  final int id;
  final String name;
  final String routineType;
  final String difficulty;
  final String? activityType;
  final String? description;
  final String? imagePath;
  final String? imageUrl;
  final Map<String, dynamic>? metadata;
  final String? endDate; // For custom routines with expiry
  final String? startDate; // For custom routines with start date
  final List<int>? daysList; // ISO weekday IDs (1=Monday, 7=Sunday)
  final bool isAvailable;

  YogaRoutine({
    required this.id,
    required this.name,
    required this.routineType,
    required this.difficulty,
    this.activityType,
    this.description,
    this.imagePath,
    this.imageUrl,
    this.metadata,
    this.endDate,
    this.startDate,
    this.daysList,
    this.isAvailable = true,
  });

  factory YogaRoutine.fromJson(Map<String, dynamic> json) {
    // Parse days_list or daysList field
    List<int>? parsedDaysList;
    final daysData = json['days_list'] ?? json['daysList'];
    if (daysData is List) {
      parsedDaysList = daysData
          .map((e) {
            if (e is int) return e;
            if (e is String) return int.tryParse(e);
            return null;
          })
          .whereType<int>()
          .toList();
    }

    return YogaRoutine(
      id: json['routine_yoga_id'] as int,
      name: (json['routine_yoga_name'] ?? '').toString(),
      routineType:
          (json['routine_type'] ?? json['routine_type_id'] ?? '').toString(),
      difficulty:
          (json['difficulty_level'] ?? json['difficulty'] ?? '').toString(),
      activityType: json['activity_type']?.toString(),
      description: json['description']?.toString(),
      imagePath: json['image_path']?.toString(),
      imageUrl: json['image_url']?.toString(),
      metadata: json['yoga_metadata'] as Map<String, dynamic>?,
      endDate: json['end_date']?.toString() ?? json['endDate']?.toString(),
      startDate:
          json['start_date']?.toString() ?? json['startDate']?.toString(),
      daysList: parsedDaysList,
      isAvailable: json['is_available'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'routine_yoga_id': id,
      'routine_yoga_name': name,
      'routine_type': routineType,
      'difficulty_level': difficulty,
      'activity_type': activityType,
      'description': description,
      'image_path': imagePath,
      'image_url': imageUrl,
      'yoga_metadata': metadata,
      'end_date': endDate,
      'start_date': startDate,
      'days_list': daysList,
    };
  }
}
