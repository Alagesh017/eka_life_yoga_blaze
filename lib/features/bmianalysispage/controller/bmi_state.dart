import 'package:get/get.dart';

class BMIState {
  final height = 0.0.obs;
  final weight = 0.0.obs;
  final gender = 0.obs;

  final bmi = 0.0.obs;
  final bmiCategory = ''.obs;
  final categoryColor = Rx<dynamic>(null);
}
