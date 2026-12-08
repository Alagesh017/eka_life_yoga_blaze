import 'dart:async';

import 'package:flutter_native_splash/flutter_native_splash.dart';

/// Ensures the native splash is removed once (boarding, login, or home entry).
class NativeSplashDismiss {
  NativeSplashDismiss._();

  static const Duration displayDuration = Duration(seconds: 2);

  static bool _removed = false;

  /// Call once from [main] after [runApp].
  static void schedule() {
    unawaited(Future<void>.delayed(displayDuration, remove));
  }

  static void remove() {
    if (_removed) return;
    _removed = true;
    FlutterNativeSplash.remove();
  }
}