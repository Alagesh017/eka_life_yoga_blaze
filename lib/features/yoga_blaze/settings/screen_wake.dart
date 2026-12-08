import 'package:wakelock_plus/wakelock_plus.dart';

class YogaScreenWake {
  static Future<void> acquire() => WakelockPlus.enable();

  static Future<void> release() => WakelockPlus.disable();
}