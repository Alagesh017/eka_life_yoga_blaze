// ignore_for_file: use_super_parameters, library_private_types_in_public_api, prefer_final_fields

import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:get/get.dart';
import '../../../../app/core/config/globals.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../../../widgets/custom_appbar.dart';
import '../widgets/exercise_card.dart';
import '../controller/yoga_controller.dart';
import '../../../../widgets/app_loader/app_loading_overlay.dart';
import '../../widgets/yoga_loader_scenario.dart';

class YogaPage extends StatelessWidget {
  YogaPage({Key? key}) : super(key: key);

  final YogaController controller = Get.put(YogaController());
  final _YogaPageViewController vc = Get.put(_YogaPageViewController());

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Scaffold(
        appBar: const CustomAppBar(
          imagePath: 'assets/app_logo.png',
          showMenu: true,
        ),
        body: controller.filteredExercises.isEmpty
            ? AppFullScreenLoader(
                message: YogaLoaderScenario.yogaExercises.headline,
                statusLines: YogaLoaderScenario.yogaExercises.statusLines,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(vc.username.value),
                  _buildSearchBar(),
                  Expanded(
                    child: ListView.builder(
                      itemCount: controller.filteredExercises.length,
                      itemBuilder: (context, index) {
                        final exercise = controller.filteredExercises[index];
                        return ExerciseCard(
                          exercise: exercise,
                        );
                      },
                    ),
                  )
                ],
              ),
      ),
    );
  }

  Widget _buildHeader(String username) {
    return Container(
      height: 120,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.teal300, AppColors.teal900],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Hello $username,",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: AppColors.white,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Welcome to your personalized Yoga journey",
              style: TextStyle(
                fontSize: 14,
                color: AppColors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Search Bar
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: TextField(
        controller: vc.searchController,
        decoration: InputDecoration(
          filled: true,
          fillColor: AppColors.teal100,
          hintText: "Search Yogas",
          prefixIcon: const Icon(Icons.search, color: AppColors.primaryColor),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide.none,
          ),
        ),
        onChanged: controller.updateSearchQuery,
      ),
    );
  }
}

class _YogaPageViewController extends GetxController {
  final RxString username = "User".obs;
  final TextEditingController searchController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    _initialization();
    _fetchUsername();
  }

  Future<void> _initialization() async {
    await Future.delayed(const Duration(seconds: 4));
    FlutterNativeSplash.remove();
  }

  Future<void> _fetchUsername() async {
    username.value = Globals.sharedPreferences.getString('username') ?? "User";
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }
}
