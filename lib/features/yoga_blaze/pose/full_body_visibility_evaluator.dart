import '../../yoga_practice/pose/pose_landmark.dart';
import 'full_body_visibility_state.dart';
import 'overlay_landmark_selection.dart';

class FullBodyVisibilityResult {
  const FullBodyVisibilityResult({
    required this.instant,
    required this.stable,
    required this.showOverlay,
    required this.message,
    this.voiceHintKey,
    this.speakRecoveryConfirmation = false,
  });

  final FullBodyVisibilityState instant;
  final FullBodyVisibilityState stable;
  final bool showOverlay;
  final String message;
  final String? voiceHintKey;
  final bool speakRecoveryConfirmation;
}

/// Framing gate for skeleton overlay (inference + eval continue unchanged).
class FullBodyVisibilityEvaluator {
  FullBodyVisibilityEvaluator({
    this.confidenceThreshold = 0.5,
    this.safeMargin = 0.04,
    this.stabilityWindow = const Duration(milliseconds: 400),
  });

  final double confidenceThreshold;
  final double safeMargin;
  final Duration stabilityWindow;

  bool establishedFullBody = false;
  bool activePractice = false;

  FullBodyVisibilityState _stable = FullBodyVisibilityState.bodyNotDetected;
  FullBodyVisibilityState? _pending;
  int? _pendingSinceMs;
  bool _confirmedVisibleOnce = false;

  void reset() {
    establishedFullBody = false;
    activePractice = false;
    _stable = FullBodyVisibilityState.bodyNotDetected;
    _pending = null;
    _pendingSinceMs = null;
    _confirmedVisibleOnce = false;
  }

  void setActivePractice(bool value) {
    activePractice = value;
  }

  FullBodyVisibilityResult evaluate(
    List<PoseLandmark> landmarks33,
    int timestampMs,
  ) {
    final instant = _instantState(landmarks33);
    final hint = _deriveHint(landmarks33, instant);

    if (instant == FullBodyVisibilityState.fullBodyVisible) {
      final confirmOnce = !_confirmedVisibleOnce;
      establishedFullBody = true;
      if (confirmOnce) _confirmedVisibleOnce = true;
      _stable = FullBodyVisibilityState.fullBodyVisible;
      _pending = null;
      _pendingSinceMs = null;
      return FullBodyVisibilityResult(
        instant: instant,
        stable: _stable,
        showOverlay: true,
        message: '',
        speakRecoveryConfirmation: confirmOnce,
      );
    }

    if (_pending != instant) {
      _pending = instant;
      _pendingSinceMs = timestampMs;
    } else if (_pendingSinceMs != null &&
        timestampMs - _pendingSinceMs! >= stabilityWindow.inMilliseconds) {
      _stable = instant;
    }

    final voiceKey = hint ?? 'generic';

    return FullBodyVisibilityResult(
      instant: instant,
      stable: _stable,
      showOverlay: false,
      message: instant.defaultUserMessage,
      voiceHintKey: voiceKey,
      speakRecoveryConfirmation: false,
    );
  }

  FullBodyVisibilityState _instantState(List<PoseLandmark> landmarks33) {
    if (landmarks33.isEmpty) {
      return FullBodyVisibilityState.bodyNotDetected;
    }
    if (landmarks33.length < kPoseLandmarkCount) {
      return FullBodyVisibilityState.detectionUncertain;
    }

    var detectedMajor = 0;
    for (final idx in OverlayLandmarkSelection.majorIndices) {
      final l = landmarks33[idx];
      final conf = l.visibility > l.presence ? l.visibility : l.presence;
      if (conf < 0.08) continue;
      detectedMajor++;
    }
    if (detectedMajor == 0) {
      return FullBodyVisibilityState.bodyNotDetected;
    }

    for (final idx in OverlayLandmarkSelection.majorIndices) {
      final l = landmarks33[idx];
      final conf = l.visibility > l.presence ? l.visibility : l.presence;
      if (conf < confidenceThreshold) {
        return FullBodyVisibilityState.detectionUncertain;
      }
      if (l.x < safeMargin ||
          l.x > 1.0 - safeMargin ||
          l.y < safeMargin ||
          l.y > 1.0 - safeMargin) {
        return FullBodyVisibilityState.bodyPartiallyVisible;
      }
    }
    return FullBodyVisibilityState.fullBodyVisible;
  }

  String? _deriveHint(
    List<PoseLandmark> landmarks33,
    FullBodyVisibilityState instant,
  ) {
    if (instant == FullBodyVisibilityState.fullBodyVisible ||
        landmarks33.length < kPoseLandmarkCount) {
      return null;
    }
    var anklesBad = false;
    var upperBad = false;
    var tooClose = false;

    for (final idx in OverlayLandmarkSelection.majorIndices) {
      final l = landmarks33[idx];
      final conf = l.visibility > l.presence ? l.visibility : l.presence;
      if (idx == OverlayLandmarkSelection.leftAnkle ||
          idx == OverlayLandmarkSelection.rightAnkle) {
        if (conf < confidenceThreshold || l.y > 1.0 - safeMargin) {
          anklesBad = true;
        }
      }
      if (idx == OverlayLandmarkSelection.leftShoulder ||
          idx == OverlayLandmarkSelection.rightShoulder) {
        if (conf < confidenceThreshold || l.y < safeMargin * 1.5) {
          upperBad = true;
        }
      }
      if (l.x < safeMargin * 0.75 ||
          l.x > 1.0 - safeMargin * 0.75 ||
          l.y > 1.0 - safeMargin * 0.5) {
        tooClose = true;
      }
    }
    if (anklesBad && !upperBad) return 'feet';
    if (upperBad && !anklesBad) return 'upper';
    if (tooClose) return 'distance';
    return 'generic';
  }
}