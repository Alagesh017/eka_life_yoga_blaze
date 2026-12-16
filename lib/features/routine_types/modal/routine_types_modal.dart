class RoutineTypeModel {
  final int id;
  final String routineType;
  final String description;
  final bool deleteStatus;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RoutineTypeModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  RoutineTypeModel({
    required this.id,
    required this.routineType,
    required this.description,
    required this.deleteStatus,
  });

  factory RoutineTypeModel.fromMap(Map<String, dynamic> map) {
    return RoutineTypeModel(
      id: map['id'] ?? 0,
      routineType: map['routine_type'] ?? '',
      description: map['description'] ?? '',
      deleteStatus: map['delete_status'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'routine_type': routineType,
      'description': description,
      'delete_status': deleteStatus,
    };
  }
}
