import 'package:get/get.dart';

import '../services/connectivity_service.dart';
import 'bindings/controller_bindings.dart';
import 'bindings/service_bindings.dart';

/// Single entry point for GetX DI — register all services & controllers here.
class GlobalBindings extends Bindings {
  @override
  void dependencies() {
    ServiceBindings().dependencies();
    ControllerBindings().dependencies();
    ConnectivityService.startMonitoring();
  }
}