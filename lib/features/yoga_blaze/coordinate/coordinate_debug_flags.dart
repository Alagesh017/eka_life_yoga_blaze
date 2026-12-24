import 'package:flutter/foundation.dart';

import '../../../app/core/config/globals.dart';

/// Debug-only alignment grid on the camera preview (default off).
abstract final class CoordinateDebugFlags {
  static const String preferenceKey = 'yoga_blaze_coordinate_debug_grid';

  static bool get enabled {
    if (!kDebugMode) return false;
    return Globals.sharedPreferences.getBool(preferenceKey) ?? false;
  }

  static Future<void> setEnabled(bool value) async {
    if (!kDebugMode) return;
    await Globals.sharedPreferences.setBool(preferenceKey, value);
  }
}