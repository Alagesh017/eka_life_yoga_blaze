import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../../profile_completion/navigation/profile_completion_navigation.dart';
import '../../profile_completion/profile_completion_progress.dart';
import '../../../widgets/buttons/profile_flow_dual_nav.dart';
import '../controller/bmrcontroller.dart';
import '../service/api_service.dart';

class CalculateBMRButton extends StatelessWidget {
  final BMRController controller;
  final BMRService service;

  const CalculateBMRButton({
    super.key,
    required this.controller,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 700;
    final isVerySmallScreen = size.height < 650;
    final horizontalPadding = size.width < 360 ? 12.0 : 16.0;

    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          isSmallScreen ? 8 : 10,
          horizontalPadding,
          isSmallScreen ? 10 : 12,
        ),
        decoration: BoxDecoration(
          color: ProfileFlowTheme.cardSurface(context),
          boxShadow: [
            BoxShadow(
              color: ProfileFlowTheme.cardShadow(context),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: Obx(
          () => ProfileFlowDualNav(
            padding: EdgeInsets.zero,
            height: isVerySmallScreen
                ? 44
                : isSmallScreen
                    ? 48
                    : 52,
            nextLabel: size.width < 360
                ? 'Calculate & Continue'
                : 'Calculate BMR & Continue',
            onBack: () => ProfileCompletionNavigation.goBackFrom(
                  ProfileCompletionProgress.stepBmr,
                ),
            isLoading: controller.isLoading.value,
            nextEnabledAppearance: controller.isStartButtonEnabled.value,
            onNext: controller.isStartButtonEnabled.value
                ? () => controller.submitBMRData(
                      service: service,
                      context: context,
                    )
                : null,
          ),
        ),
      ),
    );
  }
}