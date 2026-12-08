import 'yoga_sequence_config.dart';

/// Tracks per-step accuracy during a sequence session (camera).
class YogaSequenceRuntime {
  YogaSequenceRuntime._();

  static YogaSequenceConfig config = const YogaSequenceConfig(isSequence: false);
  static final List<Map<String, dynamic>> stepAccuracies = [];
  static int _recordedUpToStep = -1;

  static void configure(YogaSequenceConfig c) {
    config = c;
    resetProgress();
  }

  static void resetProgress() {
    stepAccuracies.clear();
    _recordedUpToStep = -1;
    evalTotalSteps = 1;
  }

  /// Steps from API metadata (`is_sequence` on yoga_main).
  static bool get enabled => config.isSequence && config.totalSteps > 1;

  /// Steps from eval dispatcher (`totalSteps` in dart logic) when API flag is missing.
  static int evalTotalSteps = 1;

  /// True only for API-flagged sequence yogas — not when eval returns totalSteps.
  static bool get isActiveSession => enabled;

  static int get sessionTotalSteps =>
      evalTotalSteps > 1 ? evalTotalSteps : config.totalSteps;

  /// Call when generated dart logic reports a completed step (before index advances).
  static void recordStepIfNeeded({
    required int stepIndex,
    required int accuracy,
    required int holdSeconds,
  }) {
    if (!isActiveSession) return;
    if (stepIndex <= _recordedUpToStep) return;
    stepAccuracies.add({
      'step_number': stepIndex + 1,
      'step_index': stepIndex,
      'title': config.stepTitle(stepIndex),
      'accuracy': accuracy,
    });
    _recordedUpToStep = stepIndex;
  }

  static void recordSkippedStep(int stepIndex) {
    if (!isActiveSession) return;
    if (stepIndex <= _recordedUpToStep) return;
    stepAccuracies.add({
      'step_number': stepIndex + 1,
      'step_index': stepIndex,
      'title': config.stepTitle(stepIndex),
      'accuracy': 0,
      'skipped': true,
    });
    _recordedUpToStep = stepIndex;
  }

  static String? _coverImagePathForActivity;

  static void setCoverImagePathForActivity(String? path) {
    final p = path?.trim() ?? '';
    if (p.isEmpty) {
      _coverImagePathForActivity = null;
      return;
    }
    const base =
        'https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/';
    if (p.startsWith(base)) {
      _coverImagePathForActivity = p.substring(base.length);
    } else {
      _coverImagePathForActivity = p.replaceFirst(RegExp(r'^/+'), '');
    }
  }

  static const int secondsPerStepHold = 1;

  static int get completedStepCount => stepAccuracies.length;

  static int sessionHoldSeconds() => completedStepCount * secondsPerStepHold;

  static int sessionAverageAccuracy() {
    if (stepAccuracies.isEmpty) return 0;
    var sum = 0;
    for (final row in stepAccuracies) {
      final a = row['accuracy'];
      if (a is num) sum += a.round();
    }
    return (sum / stepAccuracies.length).round().clamp(0, 100);
  }

  static Map<String, dynamic> activityExtras() {
    if (!isActiveSession) return {};
    if (stepAccuracies.isEmpty) return {};
    return {
      'is_sequence': true,
      'total_steps': sessionTotalSteps,
      'step_names': config.stepNameList(),
      'step_accuracies': List<Map<String, dynamic>>.from(stepAccuracies),
      if (_coverImagePathForActivity != null)
        'cover_image': _coverImagePathForActivity,
    };
  }
}
