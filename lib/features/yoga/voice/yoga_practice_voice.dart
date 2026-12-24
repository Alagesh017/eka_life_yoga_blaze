import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../yoga_calculation/calculation.dart';
import '../yoga_sequence/yoga_sequence_runtime.dart';

/// Voice coach for yoga camera + phone placement (legacy [CameraView] parity).
class YogaPracticeVoice {
  FlutterTts? _tts;
  bool _disposed = false;
  String _lastDedupeKey = '';
  DateTime? _lastSpokenAt;
  int _lastSequenceStepSpoken = -1;

  static const Duration _minRepeatInterval = Duration(seconds: 9);
  static const Duration _framingCooldown = Duration(seconds: 5);
  DateTime? _lastFramingSpokenAt;
  String _lastFramingKey = '';
  static const String formCoachDefault =
      'Refer to the image and do it correctly.';

  Future<void> ensureReady() async {
    if (_disposed || _tts != null) return;
    final tts = FlutterTts();
    try {
      await tts.setVolume(1.0);
      await tts.setSpeechRate(0.42);
      await tts.setPitch(1.0);
      if (Platform.isAndroid) {
        await tts.awaitSpeakCompletion(false);
      }
      _tts = tts;
    } catch (e) {
      debugPrint('YogaPracticeVoice init failed: $e');
    }
  }

  Future<void> stop() async {
    final tts = _tts;
    if (tts == null) return;
    try {
      await tts.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    _disposed = true;
    await stop();
    _tts = null;
  }

  Future<void> speak(
    String text, {
    String? dedupeKey,
    bool force = false,
  }) async {
    final trimmed = text.trim();
    if (_disposed || trimmed.isEmpty) return;
    await ensureReady();
    final tts = _tts;
    if (tts == null) return;

    final key = dedupeKey ?? trimmed;
    final now = DateTime.now();
    if (!force &&
        key == _lastDedupeKey &&
        _lastSpokenAt != null &&
        now.difference(_lastSpokenAt!) < _minRepeatInterval) {
      return;
    }
    _lastDedupeKey = key;
    _lastSpokenAt = now;

    try {
      await tts.stop();
      await tts.speak(trimmed);
    } catch (e) {
      debugPrint('YogaPracticeVoice speak failed: $e');
    }
  }

  /// Red alert band (5–20%): short, clear coach line (not hold-interval clips).
  Future<void> speakLowAccuracyAlert() async {
    await speak(
      _formCoachSpeech(),
      dedupeKey: 'low_acc_alert',
      force: true,
    );
  }

  /// Low-accuracy coach pulse (annotation text when backend sends one).
  Future<void> speakFormCoachPulse() async {
    await speakLowAccuracyAlert();
  }

  String _formCoachSpeech() {
    final type = Calculation.annotationType;
    final body = Calculation.annotation.trim();
    final label = Calculation.annotationLabel.trim();
    if (type == 'false') {
      if (body.isNotEmpty) return body;
      if (label.isNotEmpty) return label;
    }
    return formCoachDefault;
  }

  /// Framing reminders — longer cooldown, no [stop] so coaching is not cut off.
  Future<void> speakFramingReminder(
    String text, {
    required String dedupeKey,
  }) async {
    final trimmed = text.trim();
    if (_disposed || trimmed.isEmpty) return;
    await ensureReady();
    final tts = _tts;
    if (tts == null) return;

    final now = DateTime.now();
    if (dedupeKey == _lastFramingKey &&
        _lastFramingSpokenAt != null &&
        now.difference(_lastFramingSpokenAt!) < _framingCooldown) {
      return;
    }
    _lastFramingKey = dedupeKey;
    _lastFramingSpokenAt = now;

    try {
      await tts.speak(trimmed);
    } catch (e) {
      debugPrint('YogaPracticeVoice framing failed: $e');
    }
  }

  Future<void> speakSequenceStep(int stepIndex) async {
    if (!YogaSequenceRuntime.isActiveSession || _disposed) return;
    if (stepIndex == _lastSequenceStepSpoken) return;
    final title = YogaSequenceRuntime.config.stepTitle(stepIndex).trim();
    if (title.isEmpty) return;
    _lastSequenceStepSpoken = stepIndex;
    await speak(title, dedupeKey: 'seq:$stepIndex', force: true);
  }

}