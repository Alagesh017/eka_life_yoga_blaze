import 'package:get/get.dart';

import '../models/camera_performance_level.dart';
import '../services/camera_performance_settings.dart';

class PerformanceSettingsController extends GetxController {
  final Rx<CameraPerformanceLevel> level =
      CameraPerformanceLevel.medium.obs;

  @override
  void onInit() {
    super.onInit();
    level.value = CameraPerformanceSettings.load();
  }

  Future<void> setLevel(CameraPerformanceLevel value) async {
    level.value = value;
    await CameraPerformanceSettings.save(value);
  }
}
