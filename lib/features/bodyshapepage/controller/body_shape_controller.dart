import 'package:get/get.dart';

import '../../../app/core/config/globals.dart';
import '../../profile_completion/profile_completion_progress.dart';
import '../model/body_shape_model.dart';

class BodyShapeController extends GetxController {
  final selectedGender = 0.obs;
  final selectedShape = RxnString();
  final carouselPageIndex = 0.obs;

  /// Carousel widget scrolls when this is set (then cleared by the widget).
  final carouselGoTo = RxnInt();

  List<BodyShape> get bodyShapes =>
      selectedGender.value == 0 ? femaleBodyShapes : maleBodyShapes;

  @override
  void onInit() {
    super.onInit();
  _restoreFromPrefs();
  }

  void refreshFromPrefs() => _restoreFromPrefs();

  void _restoreFromPrefs() {
    final genderStr = Globals.sharedPreferences.getString('gender');
    if (genderStr != null && genderStr.isNotEmpty) {
      selectedGender.value = genderStr.toLowerCase() == 'male' ? 1 : 0;
    } else {
      selectedGender.value = ProfileCompletionProgress.genderIndex();
    }

    final savedShape = Globals.sharedPreferences.getString('selectedShape');
    if (savedShape != null && savedShape.isNotEmpty) {
      selectedShape.value = savedShape;
      final shapes = bodyShapes;
      final idx = shapes.indexWhere((s) => s.name == savedShape);
      if (idx >= 0) {
        carouselPageIndex.value = idx;
        carouselGoTo.value = idx;
      } else {
        _syncSelectionToIndex(0);
      }
    } else {
      _syncSelectionToIndex(0);
    }
  }

  void onCarouselPageChanged(int index) {
    carouselPageIndex.value = index;
    _syncSelectionToIndex(index);
    _persistShapeSelectionIfAny();
  }

  void changeGender(int gender) {
    if (selectedGender.value == gender) return;
    selectedGender.value = gender;
    carouselPageIndex.value = 0;
    _syncSelectionToIndex(0);
    carouselGoTo.value = 0;
    _persistShapeSelectionIfAny();
  }

  Future<void> _persistShapeSelectionIfAny() async {
    final shape = selectedShape.value;
    if (shape == null || shape.isEmpty) return;
    await ProfileCompletionProgress.saveBodyShapeSelection(
      genderIndex: selectedGender.value,
      shapeName: shape,
    );
    await ProfileCompletionProgress.setStep(
      ProfileCompletionProgress.stepBodyShape,
    );
  }

  void selectShape(String name) => selectedShape.value = name;

  void jumpToShapeIndex(int index) {
    if (index < 0 || index >= bodyShapes.length) return;
    carouselGoTo.value = index;
  }

  void clearCarouselGoTo() => carouselGoTo.value = null;

  void _syncSelectionToIndex(int index) {
    final shapes = bodyShapes;
    if (index >= 0 && index < shapes.length) {
      selectedShape.value = shapes[index].name;
    }
  }
}