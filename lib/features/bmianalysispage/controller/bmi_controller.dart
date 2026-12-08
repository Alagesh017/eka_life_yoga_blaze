import 'package:get/get.dart';
import '../model/bmi_model.dart';
import '../service/bmi_service.dart';
import 'bmi_state.dart';

class BMIController extends GetxController {
  final BMIService _service;
  final BMIState state = BMIState();

  BMIController(this._service);

  bool _applied = false;

  void setInputsOnce({
    required double heightCm,
    required double weightKg,
    required int genderVal,
  }) {
    syncInputs(
      heightCm: heightCm,
      weightKg: weightKg,
      genderVal: genderVal,
    );
  }

  /// Always applies latest values (e.g. after navigating back from prefs).
  void syncInputs({
    required double heightCm,
    required double weightKg,
    required int genderVal,
  }) {
    state.height.value = heightCm;
    state.weight.value = weightKg;
    state.gender.value = genderVal;
    _applied = true;
    _recompute();
  }

  void updateHeight(double h) {
    state.height.value = h;
    _recompute();
  }

  void updateWeight(double w) {
    state.weight.value = w;
    _recompute();
  }

  void updateGender(int g) {
    state.gender.value = g;
    _recompute();
  }

  void _recompute() {
    final model = BMIModel(
      height: state.height.value,
      weight: state.weight.value,
      gender: state.gender.value,
    );
    final v = model.calculateBMI();
    state.bmi.value = v;
    state.bmiCategory.value = model.getBMICategory(v);
    state.categoryColor.value = model.getCategoryColor(v);
  }

  Future<void> saveBMI() => _service.saveBMI(state.bmi.value);
}
