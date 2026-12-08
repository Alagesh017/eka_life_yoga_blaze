import '../../../app/core/config/globals.dart';
import 'package:get/get.dart';

class BMIService extends GetxService {
  Future<void> saveBMI(double bmi) async {
    await Globals.sharedPreferences.setDouble('bmi', bmi);
  }
}
