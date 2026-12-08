import 'package:get/get.dart';

import '../../profile_completion/profile_completion_progress.dart';

class AvatarController extends GetxController {
  final heightValue = 175.0.obs;
  final weightValue = 80.0.obs;
  final gender = 0.obs; 
  final avatarImage = ''.obs;

  bool _appliedGender = false;

  @override
  void onInit() {
    super.onInit();
    heightValue.value = ProfileCompletionProgress.heightCm();
    weightValue.value = ProfileCompletionProgress.weightKg();
    gender.value = ProfileCompletionProgress.genderIndex();
    _updateAvatarImage();
  }

  void hydrateFromPrefs() {
    heightValue.value = ProfileCompletionProgress.heightCm();
    weightValue.value = ProfileCompletionProgress.weightKg();
    gender.value = ProfileCompletionProgress.genderIndex();
    _updateAvatarImage();
  }

  void setGenderOnce(int g) {
    gender.value = g;
    _appliedGender = true;
    _updateAvatarImage();
  }

  void updateHeight(double newHeight) {
    heightValue.value = newHeight;
    _persistDraft();
    _updateAvatarImage();
  }

  void updateWeight(double newWeight) {
    weightValue.value = newWeight;
    _persistDraft();
    _updateAvatarImage();
  }

  Future<void> _persistDraft() async {
    await ProfileCompletionProgress.saveHeightWeightDraft(
      heightCm: heightValue.value,
      weightKg: weightValue.value,
      genderIndex: gender.value,
    );
    await ProfileCompletionProgress.setStep(
      ProfileCompletionProgress.stepHeightWeight,
    );
  }

  void updateGender(int newGender) {
    gender.value = newGender;
    _updateAvatarImage();
  }

  void _updateAvatarImage() {
    avatarImage.value =
        gender.value == 0 ? 'assets/images/womenavatar.png' : 'assets/images/manavatar.png';
  }
}
