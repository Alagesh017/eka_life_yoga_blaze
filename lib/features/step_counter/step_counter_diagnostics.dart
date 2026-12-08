import 'package:flutter/foundation.dart';

/// Console logs for step-counter debugging (filter logcat / Xcode by [StepCounter]).
class StepCounterDiagnostics {
  StepCounterDiagnostics._();

  static void log(String message) {
    debugPrint('[StepCounter] $message');
  }

  static void logError(String message, [Object? error, StackTrace? stack]) {
    debugPrint('[StepCounter] ERROR: $message');
    if (error != null) debugPrint('[StepCounter]   $error');
    if (stack != null) debugPrint('[StepCounter]   $stack');
  }
}
