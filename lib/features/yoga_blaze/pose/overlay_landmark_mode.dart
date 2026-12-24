import 'package:flutter/foundation.dart';

import '../../../app/core/config/globals.dart';

/// Visual overlay landmark delivery (evaluation path stays raw by default).
enum OverlayLandmarkMode {
  /// Newest valid native landmarks — no EMA / step clamp.
  responsive,

  /// Legacy EMA + clamp + hold (debug comparison only).
  stabilized,
}

/// Overlay mode preference (debug can switch; release is always responsive).
abstract final class OverlayLandmarkConfig {
  static const String preferenceKey = 'yoga_blaze_overlay_landmark_mode';

  static OverlayLandmarkMode load() {
    if (!kDebugMode) return OverlayLandmarkMode.responsive;
    try {
      final raw = Globals.sharedPreferences.getString(preferenceKey);
      return raw == 'stabilized'
          ? OverlayLandmarkMode.stabilized
          : OverlayLandmarkMode.responsive;
    } catch (_) {
      return OverlayLandmarkMode.responsive;
    }
  }

  static Future<void> save(OverlayLandmarkMode mode) async {
    if (!kDebugMode) return;
    try {
      await Globals.sharedPreferences.setString(preferenceKey, mode.name);
    } catch (_) {}
  }

  static String label(OverlayLandmarkMode mode) => switch (mode) {
        OverlayLandmarkMode.responsive => 'RESPONSIVE (raw overlay)',
        OverlayLandmarkMode.stabilized => 'STABILIZED (EMA overlay)',
      };
}