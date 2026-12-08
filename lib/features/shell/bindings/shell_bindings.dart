import 'package:get/get.dart';

import '../controllers/shell_controller.dart';

class ShellBindings {
  ShellBindings._();

  static void registerServices() {}

  static void registerControllers() {
    Get.lazyPut<ShellController>(() => ShellController(), fenix: true);
  }
}