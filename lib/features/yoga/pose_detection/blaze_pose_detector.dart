import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../performance/models/camera_performance_level.dart';
import '../../performance/services/camera_performance_settings.dart';
import 'pose_compat.dart';

/// BlazePose via MediaPipe `.task` models in [assets/modal].
///
/// Android: native MediaPipe PoseLandmarker + model file from assets (minSdk 29).
/// iOS: not wired in Eka yet (avoid [flutter_pose_detection] minSdk 31 requirement).
///
/// Superseded by production [PoseLandmarkerService] (`com.dce.educer/pose`).
@Deprecated(
  'Production uses PoseLandmarkerService + PoseLandmarkerPlugin. '
  'Do not use blaze_pose channel for new code.',
)
class BlazePoseDetector {
  BlazePoseDetector._();

  static final BlazePoseDetector instance = BlazePoseDetector._();

  static const _channel = MethodChannel('com.dce.educer/blaze_pose');

  bool _androidReady = false;
  String? _loadedModelKey;
  CameraPerformanceLevel? _loadedLevel;

  bool get isReady => Platform.isAndroid && _androidReady;

  Future<void> ensureInitialized() async {
    if (!Platform.isAndroid) return;

    final level = CameraPerformanceSettings.load();
    if (_loadedLevel == level && isReady) return;

    await dispose();

    final modelPath = await _materializeModel(level);
    final ok = await _channel.invokeMethod<bool>('initialize', {
      'modelPath': modelPath,
      'useGpu': level != CameraPerformanceLevel.low,
    });
    _androidReady = ok == true;
    _loadedLevel = level;
    _loadedModelKey = level.blazePoseModelAsset;
  }

  Future<void> reloadIfPerformanceChanged() async {
    final level = CameraPerformanceSettings.load();
    if (level != _loadedLevel) {
      await ensureInitialized();
    }
  }

  static String poseModelAssetFor(CameraPerformanceLevel level) {
    switch (level) {
      case CameraPerformanceLevel.low:
        return 'assets/modal/pose_landmarker_lite.task';
      case CameraPerformanceLevel.medium:
      case CameraPerformanceLevel.high:
        return 'assets/modal/pose_landmarker_full.task';
    }
  }

  Future<String> _materializeModel(CameraPerformanceLevel level) async {
    final asset = poseModelAssetFor(level);
    final data = await rootBundle.load(asset);
    final dir = await getApplicationDocumentsDirectory();
    final name = asset.split('/').last;
    final file = File('${dir.path}/$name');
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    await file.writeAsBytes(bytes, flush: true);
    debugPrint(
      'BlazePoseDetector: materialized asset=$asset bytes=${bytes.length} '
      'path=${file.path} exists=${await file.exists()}',
    );
    return file.path;
  }

  Future<List<Pose>> detectFrame({
    required List<Map<String, dynamic>> planes,
    required int width,
    required int height,
    required String format,
    required int rotationDegrees,
  }) async {
    if (!Platform.isAndroid) return [];

    await reloadIfPerformanceChanged();
    if (!isReady) await ensureInitialized();
    if (!_androidReady) return [];

    final dynamic raw = await _channel.invokeMethod('processFrame', {
      'planes': planes,
      'width': width,
      'height': height,
      'format': format,
      'rotation': rotationDegrees,
    });
    return _posesFromNative(raw);
  }

  List<Pose> _posesFromNative(dynamic raw) {
    if (raw is! Map) return [];
    final posesRaw = raw['poses'];
    if (posesRaw is! List) return [];
    final imageW = (raw['imageWidth'] as num?)?.toDouble() ?? 1;
    final imageH = (raw['imageHeight'] as num?)?.toDouble() ?? 1;
    return posesRaw
        .map((p) => _poseFromLandmarkList(p, imageW, imageH))
        .whereType<Pose>()
        .toList();
  }

  Pose? _poseFromLandmarkList(dynamic poseRaw, double imageW, double imageH) {
    final List<dynamic> landmarksRaw;
    if (poseRaw is List) {
      landmarksRaw = poseRaw;
    } else if (poseRaw is Map) {
      final inner = poseRaw['landmarks'];
      if (inner is! List) return null;
      landmarksRaw = inner;
    } else {
      return null;
    }
    final map = <PoseLandmarkType, PoseLandmark>{};
    for (final item in landmarksRaw) {
      if (item is! Map) continue;
      final index = (item['index'] as num?)?.toInt();
      if (index == null || index < 0 || index >= PoseLandmarkType.values.length) {
        continue;
      }
      final type = PoseLandmarkType.values[index];
      final xNorm = (item['x'] as num?)?.toDouble() ?? 0;
      final yNorm = (item['y'] as num?)?.toDouble() ?? 0;
      map[type] = PoseLandmark(
        x: xNorm * imageW,
        y: yNorm * imageH,
        z: (item['z'] as num?)?.toDouble() ?? 0,
        likelihood: (item['visibility'] as num?)?.toDouble() ?? 0,
      );
    }
    if (map.isEmpty) return null;
    return Pose(landmarks: map);
  }

  Future<void> dispose() async {
    if (Platform.isAndroid && _androidReady) {
      await _channel.invokeMethod('dispose');
    }
    _androidReady = false;
    _loadedLevel = null;
    _loadedModelKey = null;
  }
}