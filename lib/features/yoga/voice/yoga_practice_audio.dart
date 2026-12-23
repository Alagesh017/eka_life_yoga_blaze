import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// Background loop + hold-interval cues (legacy [CameraView] audio).
class YogaPracticeAudio {
  AudioPlayer? _background;
  AudioPlayer? _cue;
  bool _disposed = false;
  int _lastPlayedHoldSecond = 0;

  static const String backgroundAsset = 'assets/audio/background.mp3';
  static const String placementGuideAsset = 'assets/audio/CameraView.mp3';
  static const String goodAt10Asset = 'assets/audio/good.wav';
  static const String keepMovingAt20Asset = 'assets/audio/KeepMoving.mp3';
  static const String excellentAfter20Asset = 'assets/audio/Excellent.mp3';

  Future<void> startBackgroundMusic() async {
    if (_disposed) return;
    try {
      _background ??= AudioPlayer();
      await _background!.setAsset(backgroundAsset);
      if (_disposed) return;
      await _background!.setLoopMode(LoopMode.one);
      if (_disposed) return;
      await _background!.play();
    } catch (e) {
      debugPrint('YogaPracticeAudio background error: $e');
    }
  }

  /// Single placement instruction (match video), not live tilt TTS.
  Future<void> playPlacementGuide() async {
    await _playCue(placementGuideAsset);
  }

  /// Every 10s of pose hold: 10 → good, 20 → keep moving, 30+ → excellent.
  Future<void> playHoldIntervalCue(int holdSeconds) async {
    if (_disposed || holdSeconds <= 0 || holdSeconds % 10 != 0) return;
    if (holdSeconds == _lastPlayedHoldSecond) return;
    _lastPlayedHoldSecond = holdSeconds;

    final String asset;
    if (holdSeconds == 10) {
      asset = goodAt10Asset;
    } else if (holdSeconds == 20) {
      asset = keepMovingAt20Asset;
    } else {
      asset = excellentAfter20Asset;
    }
    await _playCue(asset);
  }

  void resetHoldIntervalCues() {
    _lastPlayedHoldSecond = 0;
  }

  Future<void> pauseAll() async {
    if (_disposed) return;
    try {
      await _background?.pause();
      await _cue?.pause();
    } catch (e) {
      debugPrint('YogaPracticeAudio pause: $e');
    }
  }

  Future<void> resumeBackground() async {
    if (_disposed) return;
    try {
      final bg = _background;
      if (bg != null && !bg.playing) {
        await bg.play();
      }
    } catch (e) {
      debugPrint('YogaPracticeAudio resume: $e');
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    try {
      await _cue?.stop();
      await _background?.stop();
    } catch (_) {}
    try {
      await _cue?.dispose();
      await _background?.dispose();
    } catch (_) {}
    _cue = null;
    _background = null;
  }

  Future<void> _playCue(String assetPath) async {
    if (_disposed) return;
    try {
      _cue ??= AudioPlayer();
      await _cue!.stop();
      if (_disposed) return;
      await _cue!.setAsset(assetPath);
      if (_disposed) return;
      await _cue!.play();
    } catch (e) {
      debugPrint('YogaPracticeAudio cue $assetPath: $e');
    }
  }
}