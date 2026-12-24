import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import '../../../yoga_practice/pose/pose_landmarker_service.dart';
import '../../monitoring/yoga_performance_monitor.dart';

/// Latest-frame-wins scheduling on the Dart side before YUV copies are sent to native.
///
/// Native [PoseLandmarkerPlugin] already coalesces while inference is in flight; this
/// layer avoids allocating a full YUV copy for every camera callback while waiting for
/// a landmark result from the previous submission.
class PoseFrameScheduler {
  PoseFrameScheduler(this._service);

  final PoseLandmarkerService _service;

  PreparedCameraFrame? _pending;
  bool _awaitingLandmark = false;
  bool _submitInFlight = false;

  /// Call when EventChannel delivers a landmark (any timestamp).
  void onLandmarkDelivered() {
    _awaitingLandmark = false;
    _flushPending();
  }

  void reset() {
    _pending = null;
    _awaitingLandmark = false;
    _submitInFlight = false;
  }

  /// Submit a camera frame for pose inference, or retain only the latest copy.
  void onCameraImage(
    CameraImage image, {
    required int rotation,
    required bool isBgra,
    required CameraLensDirection lensDirection,
  }) {
    YogaPerformanceMonitor.recordCameraFrame();

    final sw = Stopwatch()..start();
    final prepared = _service.prepareCameraFrame(
      image,
      rotation: rotation,
      isBgra: isBgra,
      lensDirection: lensDirection,
    );
    sw.stop();
    if (prepared == null) return;

    if (_awaitingLandmark || _submitInFlight) {
      _pending = prepared;
      YogaPerformanceMonitor.recordFrameCoalesced();
      return;
    }

    unawaited(_submit(prepared, prepareCopyMs: sw.elapsedMilliseconds));
  }

  void _flushPending() {
    if (_awaitingLandmark || _submitInFlight) return;
    final next = _pending;
    if (next == null) return;
    _pending = null;
    unawaited(_submit(next, prepareCopyMs: 0));
  }

  Future<void> _submit(
    PreparedCameraFrame prepared, {
    required int prepareCopyMs,
  }) async {
    if (_submitInFlight) {
      _pending = prepared;
      return;
    }
    _submitInFlight = true;
    _awaitingLandmark = true;
    try {
      await _service.submitPreparedFrame(prepared);
      YogaPerformanceMonitor.recordSubmittedFrame(
        prepareCopyMs: prepareCopyMs,
      );
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('PoseFrameScheduler submit failed: $e\n$st');
      }
      _awaitingLandmark = false;
    } finally {
      _submitInFlight = false;
      if (!_awaitingLandmark) {
        _flushPending();
      }
    }
  }
}
