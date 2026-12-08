import 'package:get/get.dart';

class BMRModel {
  final RxDouble bmr = 0.0.obs;
  final RxInt selectedAge = 0.obs;

  void calculateBMR(double heightCm, double weightKg, int gender, int age) {
    selectedAge.value = age;
    if (gender == 1) {
      bmr.value = (10 * weightKg) + (6.25 * heightCm) - (5 * age) + 5;
    } else {
      bmr.value = (10 * weightKg) + (6.25 * heightCm) - (5 * age) - 161;
    }
  }
}
