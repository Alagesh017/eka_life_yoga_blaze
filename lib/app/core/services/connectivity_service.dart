import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

import '../config/globals.dart';

/// Network reachability; extend with offline UI when you port from Educer-MainApp.
class ConnectivityService extends GetxService {
  final RxBool isOnline = true.obs;

  StreamSubscription<ConnectivityResult>? _subscription;

  static bool _monitoringStarted = false;

  Future<ConnectivityService> init() async {
    await _refresh();
    return this;
  }

  /// Call once from [GlobalBindings] (safe to call multiple times).
  static void startMonitoring() {
    if (_monitoringStarted) return;
    _monitoringStarted = true;

    if (!Get.isRegistered<ConnectivityService>()) return;

    final service = Get.find<ConnectivityService>();
    service._subscription?.cancel();
    service._subscription =
        Globals.connectivity.onConnectivityChanged.listen((result) {
      service._applyResult(result);
    });
    unawaited(service._refresh());
  }

  Future<void> _refresh() async {
    final result = await Globals.connectivity.checkConnectivity();
    _applyResult(result);
  }

  void _applyResult(ConnectivityResult result) {
    isOnline.value = result != ConnectivityResult.none;
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}