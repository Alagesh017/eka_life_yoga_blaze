import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app_loading_overlay.dart';

/// App-wide loading overlay. Call [show] before fetch, [hide] in `finally`.
class AppLoader {
  AppLoader._();

  static OverlayEntry? _entry;
  static int _showCount = 0;
  static String _message = 'Loading…';
  static List<String>? _statusLines;

  /// Shows blur overlay on top of the current route.
  static void show({
    String message = 'Loading…',
    List<String>? statusLines,
  }) {
    _showCount++;
    _message = message;
    _statusLines = statusLines;

    final overlay = _overlayState;
    if (overlay == null) return;

    if (_entry != null) {
      _entry!.markNeedsBuild();
      return;
    }

    _entry = OverlayEntry(
      builder: (context) => AppLoadingOverlay(
        message: _message,
        statusLines: _statusLines,
      ),
    );
    overlay.insert(_entry!);
  }

  /// Updates text while overlay stays visible (e.g. multi-step fetch).
  static void update({
    String? message,
    List<String>? statusLines,
  }) {
    if (message != null) _message = message;
    if (statusLines != null) _statusLines = statusLines;
    _entry?.markNeedsBuild();
  }

  /// Hides overlay when all nested [show] calls are balanced with [hide].
  static void hide() {
    if (_showCount > 0) _showCount--;
    if (_showCount > 0) return;
    _entry?.remove();
    _entry = null;
  }

  /// Force-remove overlay (e.g. on logout).
  static void dismissAll() {
    _showCount = 0;
    _entry?.remove();
    _entry = null;
  }

  static OverlayState? get _overlayState {
    final context = Get.overlayContext ?? Get.context;
    if (context == null) return null;
    return Overlay.maybeOf(context, rootOverlay: true);
  }
}
