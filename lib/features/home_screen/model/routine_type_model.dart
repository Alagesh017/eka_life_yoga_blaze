enum RoutineType { weightLoss, weightGain, maintenance, strength, flexibility }

extension RoutineTypeX on RoutineType {
  String get label {
    switch (this) {
      case RoutineType.weightLoss:
        return 'Weight loss';
      case RoutineType.weightGain:
        return 'Weight gain';
      case RoutineType.maintenance:
        return 'Maintenance';
      case RoutineType.strength:
        return 'Strength';
      case RoutineType.flexibility:
        return 'Flexibility';
    }
  }
}
