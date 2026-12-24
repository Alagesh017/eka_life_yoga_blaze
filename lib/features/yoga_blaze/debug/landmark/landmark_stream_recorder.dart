import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../../yoga_practice/pose/pose_inference_frame.dart';
import '../../../yoga_practice/pose/pose_landmark.dart';
import '../../../yoga_practice/settings/pose_model_from_performance.dart';
import '../../yoga/yoga_canvas_metrics.dart';
import 'landmark_recording_models.dart';

/// Debug-only recorder — disabled by default; never records images/video.
class LandmarkStreamRecorder {
  LandmarkStreamRecorder._();

  static final LandmarkStreamRecorder instance = LandmarkStreamRecorder._();

  static bool get isSupported => kDebugMode;

  bool _recording = false;
  String? _sessionName;
  int _sequence = 0;
  int _droppedPendingLines = 0;
  int _writtenFrames = 0;
  String? _lightingScenario;
  double? _lastInferenceMeanLuma;
  final List<String> _pendingLines = [];
  IOSink? _sink;
  String? _activeFilePath;
  bool _flushScheduled = false;

  static const int maxPendingLines = 256;

  bool get isRecording => _recording && isSupported;
  String? get sessionName => _sessionName;
  String? get activeFilePath => _activeFilePath;
  int get writtenFrames => _writtenFrames;
  int get droppedPendingLines => _droppedPendingLines;

  void setLightingScenario(String? tag) => _lightingScenario = tag;

  void setLastInferenceMeanLuma(double? luma) => _lastInferenceMeanLuma = luma;

  Future<void> startSession(String name) async {
    if (!isSupported) return;
    await stopSession(export: false);
    final safe =
        name.replaceAll(RegExp(r'[^\w\-.]+'), '_').replaceIfEmpty('session');
    final dir = await _recordingsDir();
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final file = File('${dir.path}/${safe}_$stamp.jsonl');
    _sink = file.openWrite(mode: FileMode.writeOnlyAppend);
    _activeFilePath = file.path;
    _sessionName = safe;
    _sequence = 0;
    _writtenFrames = 0;
    _droppedPendingLines = 0;
    _recording = true;
  }

  Future<String?> stopSession({bool export = true}) async {
    if (!isSupported) return null;
    _recording = false;
    await _flushPending();
    final path = _activeFilePath;
    await _sink?.flush();
    await _sink?.close();
    _sink = null;
    _sessionName = null;
    _activeFilePath = null;
    return export ? path : null;
  }

  void ingest(
    PoseLandmarkFrame frame, {
    PoseFrameMetadata? metadata,
    String? modelLabel,
  }) {
    if (!isRecording) return;

    final canvas = YogaCanvasMetrics.accuracyCanvasSize;
    final model = modelLabel ?? PoseModelSelection.current().shortLabel;

    final recorded = RecordedLandmarkFrame(
      sequence: _sequence++,
      timestampMs: frame.timestampMs,
      landmarks: frame.landmarks,
      bufferWidth: metadata?.bufferWidth,
      bufferHeight: metadata?.bufferHeight,
      rotationDegrees: metadata?.rotationDegrees,
      lensDirection: metadata?.lensDirection,
      modelLabel: model,
      canvasWidth: canvas.width,
      canvasHeight: canvas.height,
      lightingScenario: _lightingScenario,
      inferenceMeanLuma: _lastInferenceMeanLuma,
    );

    _pendingLines.add(jsonEncode(recorded.toJson()));
    while (_pendingLines.length > maxPendingLines) {
      _pendingLines.removeAt(0);
      _droppedPendingLines++;
    }
    _scheduleFlush();
  }

  void _scheduleFlush() {
    if (_flushScheduled) return;
    _flushScheduled = true;
    unawaited(Future.microtask(() async {
      _flushScheduled = false;
      await _flushPending();
    }));
  }

  Future<void> _flushPending() async {
    final sink = _sink;
    if (sink == null || _pendingLines.isEmpty) return;
    final batch = List<String>.from(_pendingLines);
    _pendingLines.clear();
    for (final line in batch) {
      sink.writeln(line);
      _writtenFrames++;
    }
  }

  static Future<Directory> _recordingsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/landmark_recordings');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<List<File>> listRecordingFiles() async {
    if (!isSupported) return const [];
    final dir = await _recordingsDir();
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.jsonl'))
        .toList();
    files.sort(
      (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
    );
    return files;
  }
}

extension on String {
  String replaceIfEmpty(String fallback) => isEmpty ? fallback : this;
}