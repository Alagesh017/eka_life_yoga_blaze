import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the display awake during yoga camera sessions (ref-counted).
class YogaScreenWake {
  static int _refs = 0;

  static Future<void> acquire() async {
    _refs++;
    if (_refs == 1) {
      try {
        await WakelockPlus.enable();
      } catch (e, st) {
        debugPrint('YogaScreenWake.acquire failed: $e\n$st');
      }
    }
  }

  static Future<void> release() async {
    if (_refs <= 0) {
      _refs = 0;
      return;
    }
    _refs--;
    if (_refs == 0) {
      try {
        await WakelockPlus.disable();
      } catch (e, st) {
        debugPrint('YogaScreenWake.release failed: $e\n$st');
      }
    }
  }

  /// Call when returning to foreground while a camera session is active.
  static Future<void> reassertIfHeld() async {
    if (_refs <= 0) return;
    try {
      await WakelockPlus.enable();
    } catch (e, st) {
      debugPrint('YogaScreenWake.reassert failed: $e\n$st');
    }
  }
}
