import 'dart:async';
import 'package:get/get.dart';
import '../../../../app/core/config/env_config.dart';
import '../../../../app/core/config/globals.dart';
import '../../../../styles/themes/app_colors.dart';
import '../model/exercise_model.dart';
import '../service/api_service.dart';

class YogaController extends GetxController with StateMixin<List<Exercise>> {
  var exercises = <Exercise>[].obs;
  var searchQuery = ''.obs;
  var selectedYoga = Rxn<Exercise>();

  @override
  void onInit() {
    super.onInit();
    fetchExercises();
  }

  void fetchExercises() async {
    change([], status: RxStatus.loading());
    try {
      var fetchedExercises = await ApiService().fetchYogaData();
      exercises.assignAll(fetchedExercises);
      change(fetchedExercises, status: RxStatus.success());
    } catch (e) {
      change([], status: RxStatus.error('Failed to load exercises'));
    }
  }

  Future<void> fetchYogaDetails(int yogaId) async {
    var apiUrl = "${EnvConfig.baseUrl}/yoga_main/$yogaId";
    final email = Globals.sharedPreferences.getString('email');
    if (email != null && email.isNotEmpty) {
      apiUrl += '?email=${Uri.encodeComponent(email)}';
    }
    try {
      final response = await GetConnect().get(apiUrl).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Connection timed out');
        },
      );
      if (response.status.isOk && response.body != null) {
        final data = response.body['data'];
        selectedYoga.value = Exercise(
            title: data['title'],
            imagePath:
                "https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/${data['imagePath']}",
            metValue: data['metValue']);
      } else {
        Get.snackbar("Error", "Failed to fetch yoga details",
            backgroundColor: AppColors.redAccent, colorText: AppColors.white);
      }
    } on TimeoutException catch (_) {
      Get.snackbar("Connection Error", "Server took too long to respond",
          backgroundColor: AppColors.redAccent, colorText: AppColors.white);
    } catch (e) {
      Get.snackbar("Error", "Unable to connect to server",
          backgroundColor: AppColors.redAccent, colorText: AppColors.white);
    }
  }

  // Filtering exercises based on searchQuery
  List<Exercise> get filteredExercises {
    if (searchQuery.isEmpty) {
      return exercises;
    } else {
      return exercises
          .where((exercise) => exercise.title
              .toLowerCase()
              .contains(searchQuery.value.toLowerCase()))
          .toList();
    }
  }

  // Update search query
  void updateSearchQuery(String query) {
    searchQuery.value = query;
  }
}
