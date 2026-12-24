import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import '../../yoga/camera_view/utils/android_camera_tuning.dart';

/// Warm up camera plugins once (CameraX / AVFoundation) before first yoga screen.
class YogaBlazeCameraBootstrap {
  YogaBlazeCameraBootstrap._();

  static List<CameraDescription>? _cameras;
  static Future<void>? _initFuture;

  static Future<void> ensureInitialized() {
    return _initFuture ??= _init();
  }

  static Future<void> _init() async {
    await AndroidCameraTuning.ensureInitialized();
    try {
      _cameras = await availableCameras();
      if (kDebugMode) {
        debugPrint(
          'YogaBlazeCameraBootstrap: ${_cameras?.length ?? 0} cameras',
        );
      }
    } catch (e, st) {
      debugPrint('YogaBlazeCameraBootstrap failed: $e\n$st');
      _cameras = null;
    }
  }

  static Future<List<CameraDescription>> cameras() async {
    await ensureInitialized();
    if (_cameras != null && _cameras!.isNotEmpty) return _cameras!;
    _cameras = await availableCameras();
    return _cameras ?? const [];
  }

  static void invalidateCache() {
    _cameras = null;
    _initFuture = null;
  }
}
