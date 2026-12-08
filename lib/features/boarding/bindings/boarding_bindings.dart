import 'package:get/get.dart';

import '../controller/boarding_controller.dart';

class BoardingBindings {
  BoardingBindings._();

  static void registerServices() {}

  static void registerControllers() {
    Get.lazyPut<BoardingController>(() => BoardingController(), fenix: true);
  }
}