import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../widgets/feedback/eka_toast.dart';
import '../../../app/core/config/globals.dart';
import '../../../features/login/view/login_page.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../../../widgets/safe_area/profile_flow_body.dart';
import '../controller/body_shape_controller.dart';
import '../../profile_completion/navigation/profile_completion_navigation.dart';
import '../../profile_completion/profile_completion_progress.dart';
import '../../profile_completion/profile_completion_status.dart';
import '../widgets/body_shape_carousel.dart';
import '../widgets/body_shape_page_dots.dart';
import '../widgets/body_shape_selection_footer.dart';
import '../widgets/body_shape_tile.dart';
import '../widgets/gender_toggle_row.dart';
import '../widgets/next_button.dart';

class BodyShapePage extends GetView<BodyShapeController> {
  final String email;
  final String password;

  const BodyShapePage({
    super.key,
    required this.email,
    required this.password,
  });

  @override
  Widget build(BuildContext context) {
    controller.refreshFromPrefs();
    const double pageHPad = 16.0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final isGoogleUser =
            (Globals.sharedPreferences.getString('google_user') ?? '')
                    .toLowerCase() ==
                'yes';
        if (isGoogleUser) {
          Get.offAll(() => const LoginPage());
        }
      },
      child: Scaffold(
        backgroundColor: ProfileFlowTheme.pageBackground(context),
        body: ProfileFlowBody(
          extraTop: 6,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: pageHPad),
                child: BodyShapeTitle(),
              ),
              const SizedBox(height: 6),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: pageHPad),
                child: GenderToggleRow(),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final screenW = MediaQuery.sizeOf(context).width;
                    final side = math
                        .min(screenW * 0.86, constraints.maxHeight * 0.96)
                        .clamp(228.0, 340.0);
                    return Center(
                      child: SizedBox(
                        height: side,
                        width: double.infinity,
                        child: const BodyShapeCarousel(),
                      ),
                    );
                  },
                ),
              ),
              const BodyShapePageDots(),
              const BodyShapeSelectionFooter(),
              SafeArea(
                top: false,
                child: NextButton(
                    onSkip: ProfileCompletionStatus.isProfileIncomplete()
                        ? () async {
                            await ProfileCompletionNavigation.skipWizardToHome();
                          }
                        : null,
                    onNext: () async {
                      final val = controller.selectedShape.value;
                      if (val == null || val.isEmpty) {
                        EkaToast.show(
                          context,
                          message: 'Please select a body shape to continue',
                          type: EkaToastType.warning,
                        );
                        return;
                      }
                      final genderIndex = controller.selectedGender.value;
                      await ProfileCompletionProgress.saveBodyShapeDraft(
                        genderIndex: genderIndex,
                        shapeName: val,
                      );
                      ProfileCompletionNavigation.goToStep(
                        ProfileCompletionProgress.stepHeightWeight,
                        clearStack: true,
                      );
                    },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
