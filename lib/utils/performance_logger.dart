// Performance logging utility to help identify bottlenecks
import 'package:flutter/foundation.dart';

class PerformanceLogger {
  static final Map<String, DateTime> _timers = {};

  /// Start a performance timer
  static void start(String label) {
    _timers[label] = DateTime.now();
    if (kDebugMode) {
      debugPrint('⏱[$label] Started');
    }
  }

  /// End a performance timer and log the elapsed time
  static void end(String label) {
    final start = _timers[label];
    if (start == null) {
      if (kDebugMode) {
        debugPrint('[$label] Timer not found - did you call start()?');
      }
      return;
    }

    final elapsed = DateTime.now().difference(start);
    final ms = elapsed.inMilliseconds;

    // Color-coded output based on duration
    String emoji;
    if (ms < 100) {
      emoji = '🟢'; // Fast
    } else if (ms < 500) {
      emoji = '🟡'; // Moderate
    } else if (ms < 1000) {
      emoji = '🟠'; // Slow
    } else {
      emoji = '🔴'; // Very slow
    }

    if (kDebugMode) {
      debugPrint('$emoji [$label] Completed in ${ms}ms');
    }

    _timers.remove(label);
  }

  /// Measure execution time of an async function
  static Future<T> measure<T>(String label, Future<T> Function() fn) async {
    start(label);
    try {
      final result = await fn();
      end(label);
      return result;
    } catch (e) {
      end(label);
      if (kDebugMode) {
        debugPrint(' [$label] Error: $e');
      }
      rethrow;
    }
  }

  /// Measure execution time of a sync function
  static T measureSync<T>(String label, T Function() fn) {
    start(label);
    try {
      final result = fn();
      end(label);
      return result;
    } catch (e) {
      end(label);
      if (kDebugMode) {
        debugPrint(' [$label] Error: $e');
      }
      rethrow;
    }
  }
}

// Extension methods for easy use
extension FuturePerformanceLogger<T> on Future<T> {
  /// Measure this Future's execution time
  Future<T> timed(String label) {
    return PerformanceLogger.measure(label, () => this);
  }
}

// Example usage:
// 
// await fetchRoutines().timed('Fetch Routines');
//
// Or:
// 
// PerformanceLogger.start('Home Bootstrap');
// await _bootstrap();
// PerformanceLogger.end('Home Bootstrap');
//
// Or:
//
// final routines = await PerformanceLogger.measure('Fetch Routines', () => fetchRoutines());
