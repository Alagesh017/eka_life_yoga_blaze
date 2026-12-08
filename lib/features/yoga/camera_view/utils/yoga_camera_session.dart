import 'dart:async';

/// Single app-wide queue so only one open/stop/dispose sequence runs at a time.
/// Prevents rear/front switch races and "camera in use" black screens on Android.
class YogaCameraSession {
  YogaCameraSession._();

  static Future<void> _tail = Future.value();

  static bool transitionInProgress = false;

  static Future<T> run<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _tail = _tail.then((_) async {
      transitionInProgress = true;
      try {
        if (!completer.isCompleted) {
          completer.complete(await operation());
        }
      } catch (e, st) {
        if (!completer.isCompleted) {
          completer.completeError(e, st);
        }
      } finally {
        transitionInProgress = false;
      }
    });
    return completer.future;
  }

  static void resetQueue() {
    _tail = Future.value();
    transitionInProgress = false;
  }
}
