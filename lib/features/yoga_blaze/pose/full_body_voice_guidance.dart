import '../../yoga/voice/yoga_practice_voice.dart';
import 'full_body_visibility_state.dart';

/// Spoken framing hints (low priority — does not preempt coaching TTS).
class FullBodyVoiceGuidance {
  FullBodyVoiceGuidance(this._voice);

  final YogaPracticeVoice _voice;

  static const String primaryFraming =
      'Please fit your full body inside the camera view.';

  FullBodyVisibilityVoiceState _last = FullBodyVisibilityVoiceState.idle;
  FullBodyVisibilityState? _lastInstant;
  DateTime? _lastSpokenAt;
  static const Duration cooldown = Duration(seconds: 5);

  Future<void> onHint({
    required FullBodyVisibilityState instant,
    required String? hintKey,
    bool recoveryConfirmation = false,
  }) async {
    final now = DateTime.now();
    final firstSample = _lastInstant == null;
    final enteredFramingIssue = instant != FullBodyVisibilityState.fullBodyVisible &&
        _lastInstant == FullBodyVisibilityState.fullBodyVisible;
    _lastInstant = instant;

    if (recoveryConfirmation) {
      if (_lastSpokenAt != null &&
          now.difference(_lastSpokenAt!) < cooldown) {
        return;
      }
      await _voice.speakFramingReminder(
        'Perfect. Your full body is visible.',
        dedupeKey: 'framing:recovered',
      );
      _lastSpokenAt = now;
      _last = FullBodyVisibilityVoiceState.full;
      return;
    }

    if (instant == FullBodyVisibilityState.fullBodyVisible) return;

    final key = hintKey ?? 'generic';
    if (!firstSample &&
        !enteredFramingIssue &&
        _lastSpokenAt != null &&
        now.difference(_lastSpokenAt!) < cooldown) {
      return;
    }

    final text = _messageForKey(key);
    await _voice.speakFramingReminder(text, dedupeKey: 'framing:$key');
    _lastSpokenAt = now;
    _last = FullBodyVisibilityVoiceState.warning;
  }

  void reset() {
    _last = FullBodyVisibilityVoiceState.idle;
    _lastInstant = null;
    _lastSpokenAt = null;
  }

  String _messageForKey(String key) => switch (key) {
        'feet' => 'Please make sure your feet are visible.',
        'upper' =>
          'Please adjust your position to fit your full body inside the frame.',
        'distance' =>
          'Please move slightly farther away from the camera.',
        'generic' => primaryFraming,
        _ => primaryFraming,
      };
}

enum FullBodyVisibilityVoiceState { idle, warning, full }