import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../yoga_practice/pose/pose_landmark.dart';
import '../../yoga_practice/pose/pose_landmarker_service.dart';
import '../../yoga_practice/settings/pose_model_from_performance.dart';

enum MeditationFacePresence {
  idle,
  initializing,
  present,
  absent,
  noCameraPermission,
  cameraUnavailable,
}

/// Hidden front-camera stream + MediaPipe BlazePose (`.task` assets) for sessions.
class MeditationFacePresenceMonitor {
  MeditationFacePresenceMonitor({this.onPresenceChanged});

  static const PoseModelSelection _liteModel = PoseModelSelection(
    assetPath: 'assets/modal/pose_landmarker_lite.task',
    shortLabel: 'Blaze lite',
    useGpu: false,
  );

  /// Serialize camera bind/unbind — avoids CameraX "too many use cases" on fast back.
  static Future<void> _cameraGate = Future.value();

  static Future<T> _runCameraExclusive<T>(Future<T> Function() action) async {
    final previous = _cameraGate;
    final done = Completer<void>();
    _cameraGate = done.future;
    await previous;
    try {
      return await action();
    } finally {
      if (!done.isCompleted) done.complete();
    }
  }

  final void Function(MeditationFacePresence presence)? onPresenceChanged;

  final PoseLandmarkerService _poseService = PoseLandmarkerService();

  CameraController? _controller;
  CameraDescription? _camera;
  StreamSubscription<PoseLandmarkFrame>? _landmarkSub;
  bool _active = false;
  int _epoch = 0;
  MeditationFacePresence _presence = MeditationFacePresence.idle;

  static const _absentHold = Duration(milliseconds: 2200);
  static const _presentHold = Duration(milliseconds: 900);

  DateTime? _lastEngagedAt;
  int _engagedStreak = 0;
  bool _stablePresent = false;

  MeditationFacePresence get presence => _presence;

  bool _isStale(int startEpoch) => startEpoch != _epoch;

  Future<bool> start() {
    return _runCameraExclusive(() => _startLocked());
  }

  Future<void> stop() {
    return _runCameraExclusive(() => _stopLocked());
  }

  Future<bool> _startLocked() async {
    if (_active) {
      return _presence != MeditationFacePresence.noCameraPermission &&
          _presence != MeditationFacePresence.cameraUnavailable;
    }

    final startEpoch = _epoch;
    _resetTracking();
    _setPresence(MeditationFacePresence.initializing);

    final permission = await Permission.camera.request();
    if (_isStale(startEpoch)) return false;
    if (!permission.isGranted) {
      _setPresence(MeditationFacePresence.noCameraPermission);
      return false;
    }

    CameraController? controller;
    try {
      await _poseService.initialize(_liteModel);
      if (_isStale(startEpoch)) return false;

      await _poseService.start();
      if (_isStale(startEpoch)) return false;

      await _landmarkSub?.cancel();
      _landmarkSub = _poseService.landmarkFrames.listen(_onLandmarkFrame);

      final cameras = await availableCameras();
      if (_isStale(startEpoch)) return false;
      if (cameras.isEmpty) {
        _setPresence(MeditationFacePresence.cameraUnavailable);
        return false;
      }

      _camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      controller = CameraController(
        _camera!,
        ResolutionPreset.low,
        enableAudio: false,
        imageFormatGroup: PoseLandmarkerService.preferredImageFormat,
      );
      _controller = controller;
      await controller.initialize();
      if (_isStale(startEpoch)) {
        await _disposeController(controller);
        _controller = null;
        return false;
      }

      try {
        await controller.setFocusMode(FocusMode.auto);
        await controller.setExposureMode(ExposureMode.auto);
      } catch (_) {}

      await controller.startImageStream(_onCameraImage);
      if (_isStale(startEpoch)) {
        await _disposeController(controller);
        _controller = null;
        return false;
      }

      _active = true;
      return true;
    } catch (e, st) {
      debugPrint('[MeditationPose] start failed: $e\n$st');
      await _disposeController(controller ?? _controller);
      _controller = null;
      try {
        await _poseService.stop();
      } catch (_) {}
      if (!_isStale(startEpoch)) {
        _setPresence(MeditationFacePresence.cameraUnavailable);
      }
      return false;
    }
  }

  Future<void> _stopLocked() async {
    _epoch++;
    _active = false;
    _resetTracking();
    await _releaseHardware();
    _setPresence(MeditationFacePresence.idle);
  }

  Future<void> _releaseHardware() async {
    final controller = _controller;
    _controller = null;

    if (controller != null) {
      await _disposeController(controller);
    }

    _camera = null;
    await _landmarkSub?.cancel();
    _landmarkSub = null;

    try {
      await _poseService.stop();
    } catch (_) {}
  }

  Future<void> _disposeController(CameraController? controller) async {
    if (controller == null) return;
    try {
      if (controller.value.isInitialized &&
          controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
    } catch (_) {}
    try {
      await controller.dispose();
    } catch (_) {}
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  void _resetTracking() {
    _stablePresent = false;
    _engagedStreak = 0;
    _lastEngagedAt = null;
  }

  void _onCameraImage(CameraImage image) {
    if (!_active) return;

    final c = _controller;
    final d = _camera;
    if (c == null || d == null) return;

    final dev = switch (c.value.deviceOrientation) {
      DeviceOrientation.portraitUp => 0,
      DeviceOrientation.landscapeLeft => 90,
      DeviceOrientation.portraitDown => 180,
      DeviceOrientation.landscapeRight => 270,
    };
    final front = d.lensDirection == CameraLensDirection.front;
    final rotation = front
        ? (d.sensorOrientation + dev) % 360
        : (d.sensorOrientation - dev + 360) % 360;

    final isBgra = image.format.group == ImageFormatGroup.bgra8888;
    _poseService.processCameraFrame(
      image,
      rotation: rotation,
      isBgra: isBgra,
      lensDirection: d.lensDirection,
    );
  }

  void _onLandmarkFrame(PoseLandmarkFrame frame) {
    if (!_active) return;
    final engaged = _isPersonInFrame(frame.landmarks);
    _applyDetection(engaged);
  }

  static PoseLandmark? _landmarkAt(List<PoseLandmark> landmarks, int index) {
    for (final lm in landmarks) {
      if (lm.index == index) return lm;
    }
    if (index >= 0 && index < landmarks.length) {
      final lm = landmarks[index];
      if (lm.index == index || landmarks.length == kPoseLandmarkCount) {
        return lm;
      }
    }
    return null;
  }

  static double _confidence(PoseLandmark lm) =>
      math.max(lm.visibility, lm.presence);

  /// Upper body visible and large enough — person facing the camera.
  bool _isPersonInFrame(List<PoseLandmark> landmarks) {
    if (landmarks.isEmpty) return false;

    const noseIndex = 0;
    const leftShoulderIndex = 11;
    const rightShoulderIndex = 12;

    final nose = _landmarkAt(landmarks, noseIndex);
    final leftShoulder = _landmarkAt(landmarks, leftShoulderIndex);
    final rightShoulder = _landmarkAt(landmarks, rightShoulderIndex);
    if (nose == null || leftShoulder == null || rightShoulder == null) {
      return false;
    }

    for (final lm in [nose, leftShoulder, rightShoulder]) {
      if (_confidence(lm) < 0.45) return false;
    }

    double minX = double.infinity;
    double maxX = -double.infinity;
    double minY = double.infinity;
    double maxY = -double.infinity;
    var counted = 0;

    for (final lm in landmarks) {
      if (_confidence(lm) < 0.35) continue;
      minX = math.min(minX, lm.x);
      maxX = math.max(maxX, lm.x);
      minY = math.min(minY, lm.y);
      maxY = math.max(maxY, lm.y);
      counted++;
    }

    if (counted < 5) return false;

    final boxW = maxX - minX;
    final boxH = maxY - minY;
    if (boxW <= 0 || boxH <= 0) return false;

    final ratio = boxW * boxH;
    if (ratio < 0.06) return false;

    if (nose.x < minX || nose.x > maxX || nose.y < minY || nose.y > maxY) {
      return false;
    }

    return true;
  }

  void _applyDetection(bool engaged) {
    final now = DateTime.now();

    if (engaged) {
      _lastEngagedAt = now;
      _engagedStreak++;
    } else if (_lastEngagedAt != null &&
        now.difference(_lastEngagedAt!) > const Duration(milliseconds: 1200)) {
      _engagedStreak = 0;
    }

    if (!_stablePresent) {
      if (_engagedStreak >= 2) {
        _stablePresent = true;
        _setPresence(MeditationFacePresence.present);
      } else {
        _setPresence(MeditationFacePresence.initializing);
      }
      return;
    }

    final sinceEngaged = _lastEngagedAt == null
        ? const Duration(days: 1)
        : now.difference(_lastEngagedAt!);

    if (sinceEngaged >= _absentHold) {
      _stablePresent = false;
      _engagedStreak = 0;
      _setPresence(MeditationFacePresence.absent);
      return;
    }

    if (engaged || sinceEngaged < _presentHold) {
      _setPresence(MeditationFacePresence.present);
    }
  }

  void _setPresence(MeditationFacePresence next) {
    if (_presence == next) return;
    _presence = next;
    onPresenceChanged?.call(next);
  }
}