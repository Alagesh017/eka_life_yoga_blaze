import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../config/globals.dart';
import 'connectivity_error.dart';

class ConnectivityService extends GetxService {
  static Connectivity get _connectivity => Globals.connectivity;

  static const String _offlineDialogRouteName = 'connectivity_offline';

  /// True while our offline modal route should be on screen.
  static bool _isOfflineDialogVisible = false;
  static bool _isRetryInProgress = false;
  static bool _monitoringStarted = false;
  static StreamSubscription<ConnectivityResult>? _subscription;
  static Timer? _foregroundPollTimer;
  static final _LifecycleHook _lifecycle = _LifecycleHook();

  /// Call once at app start (safe to call multiple times).
  static void startMonitoring() {
    if (_monitoringStarted) return;
    _monitoringStarted = true;

    _subscription?.cancel();
    _subscription = _connectivity.onConnectivityChanged.listen((result) {
      unawaited(_processResult(result));
    });

    _lifecycle.attach();
    _startForegroundPolling();
    unawaited(checkConnectivity(silent: true));
  }

  @Deprecated('Use startMonitoring')
  static void registerConnectivityListener() => startMonitoring();

  static void _startForegroundPolling() {
    _foregroundPollTimer?.cancel();
    _foregroundPollTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (_isRetryInProgress) return;
        unawaited(checkConnectivity(silent: true));
      },
    );
  }

  static Future<void> _refreshAction() async {
    if (_isRetryInProgress) return;
    _isRetryInProgress = true;
    try {
      ConnectivityResult result;
      try {
        result = await _connectivity.checkConnectivity();
      } on PlatformException {
        return;
      }

      if (_hasConnectivity(result)) {
        await _closeOfflineDialogIfOpen();
      }
    } finally {
      _isRetryInProgress = false;
    }
  }

  static BuildContext? _navigatorContext() {
    return Get.overlayContext ?? Get.context ?? Get.key.currentContext;
  }

  static Future<void> _closeOfflineDialogIfOpen() async {
    final shouldClose =
        _isOfflineDialogVisible || Get.isDialogOpen == true;
    if (!shouldClose) return;

    final overlay = _navigatorContext();
    if (overlay != null && overlay.mounted) {
      final nav = Navigator.of(overlay, rootNavigator: true);
      if (nav.canPop()) {
        nav.pop();
        await Future<void>.delayed(const Duration(milliseconds: 16));
      }
    } else if (Get.isDialogOpen == true) {
      Get.back();
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }

    _isOfflineDialogVisible = false;
  }

  /// Device has no Wi‑Fi or mobile data according to the OS.
  static Future<bool> isDeviceOffline() async {
    try {
      final result = await _connectivity.checkConnectivity();
      return !_hasConnectivity(result);
    } on PlatformException {
      return true;
    }
  }

  static Future<void> checkConnectivity({bool silent = false}) async {
    if (_isRetryInProgress) return;

    ConnectivityResult result;

    try {
      result = await _connectivity.checkConnectivity();
    } on PlatformException catch (_) {
      if (!silent) displayConnectivityError();
      return;
    }

    await _processResult(result);
  }

  static Future<void> _processResult(ConnectivityResult result) async {
    if (!_hasConnectivity(result)) {
      if (!_isOfflineDialogVisible && !_isRetryInProgress) {
        displayConnectivityError();
      }
      return;
    }
    await _closeOfflineDialogIfOpen();
  }

  static bool _hasConnectivity(ConnectivityResult result) {
    return result == ConnectivityResult.wifi ||
        result == ConnectivityResult.mobile ||
        result == ConnectivityResult.ethernet ||
        result == ConnectivityResult.vpn;
  }

  static void displayConnectivityError() {
    if (_isOfflineDialogVisible || _isRetryInProgress) return;

    void present() {
      if (_isOfflineDialogVisible || _isRetryInProgress) return;

      final overlay = _navigatorContext();
      if (overlay == null || !overlay.mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) => present());
        return;
      }

      _isOfflineDialogVisible = true;

      showDialog<void>(
        context: overlay,
        useRootNavigator: true,
        barrierDismissible: false,
        routeSettings: const RouteSettings(name: _offlineDialogRouteName),
        builder: (dialogContext) => const ConnectivityError(
          refreshAction: _refreshAction,
        ),
      ).whenComplete(() {
        _isOfflineDialogVisible = false;
      });
    }

    present();
  }

  static void disposeMonitoring() {
    _subscription?.cancel();
    _subscription = null;
    _foregroundPollTimer?.cancel();
    _foregroundPollTimer = null;
    _lifecycle.detach();
    _monitoringStarted = false;
    _isOfflineDialogVisible = false;
    _isRetryInProgress = false;
  }
}

class _LifecycleHook with WidgetsBindingObserver {
  bool _attached = false;

  void attach() {
    if (_attached) return;
    WidgetsBinding.instance.addObserver(this);
    _attached = true;
  }

  void detach() {
    if (!_attached) return;
    WidgetsBinding.instance.removeObserver(this);
    _attached = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ConnectivityService.checkConnectivity());
    }
  }
}
