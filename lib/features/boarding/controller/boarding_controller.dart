import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/core/config/globals.dart';
import '../../../core/constants/asset_paths.dart';
import '../../login/view/login_page.dart';

class OnboardingSlide {
  const OnboardingSlide({
    required this.imageAsset,
    required this.title,
    required this.subtitle,
  });

  final String imageAsset;
  final String title;
  final String subtitle;
}

class BoardingController extends GetxController {
  static const List<OnboardingSlide> slides = [
    OnboardingSlide(
      imageAsset: AssetPaths.onboardingTreePose,
      title: 'Find Your Center',
      subtitle: 'Ground yourself with calm, guided practice for every level.',
    ),
    OnboardingSlide(
      imageAsset: AssetPaths.onboardingWarrior,
      title: 'Build Lasting Strength',
      subtitle: 'Structured sessions that help you progress with confidence.',
    ),
    OnboardingSlide(
      imageAsset: AssetPaths.onboardingNatarajasana,
      title: 'Train Smarter, Live Stronger',
      subtitle: 'Your personal journey to inner peace starts now.',
    ),
  ];

  static const Duration slideTransitionDuration = Duration(milliseconds: 480);

  final RxInt currentPage = 0.obs;
  final RxBool isTransitioning = false.obs;

  bool _assetsReady = false;

  OnboardingSlide get activeSlide => slides[currentPage.value];

  bool get isLastPage => currentPage.value >= slides.length - 1;

  Future<void> nextOrFinish() async {
    if (isTransitioning.value) return;
    if (isLastPage) {
      await finishOnboarding();
      return;
    }
    isTransitioning.value = true;
    currentPage.value++;
    await Future<void>.delayed(slideTransitionDuration);
    isTransitioning.value = false;
  }

  static const String onboardingCompleteKey = 'onboarding_complete';

  Future<void> finishOnboarding() async {
    await Globals.sharedPreferences.setBool(onboardingCompleteKey, true);
    Get.off(() => const LoginPage());
  }

  Future<void> prepareAssets(BuildContext context) async {
    if (_assetsReady) return;
    _assetsReady = true;
    try {
      await Future.wait(
        slides.map(
          (s) => precacheImage(AssetImage(s.imageAsset), context),
        ),
      );
    } catch (e) {
      debugPrint('Onboarding precache: $e');
    }
  }
}