/// Walking vs standing from step count changes (no extra sensors).
enum StepMotionState { unknown, standing, walking }

class StepMotionTracker {
  int _lastSteps = -1;
  DateTime? _lastIncreaseAt;

  static const _walkingWindow = Duration(seconds: 18);

  StepMotionState update({
    required int steps,
    required bool trackingActive,
  }) {
    if (!trackingActive) return StepMotionState.unknown;
    if (steps > _lastSteps) {
      _lastIncreaseAt = DateTime.now();
      _lastSteps = steps;
    } else if (_lastSteps < 0) {
      _lastSteps = steps;
    }

    final increasedAt = _lastIncreaseAt;
    if (increasedAt != null &&
        DateTime.now().difference(increasedAt) < _walkingWindow) {
      return StepMotionState.walking;
    }
    return StepMotionState.standing;
  }

  void reset() {
    _lastSteps = -1;
    _lastIncreaseAt = null;
  }
}