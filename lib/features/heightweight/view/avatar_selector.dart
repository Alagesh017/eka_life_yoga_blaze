import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../widgets/safe_area/profile_flow_body.dart';
import '../../../widgets/buttons/profile_flow_dual_nav.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../../profile_completion/navigation/profile_completion_navigation.dart';
import '../../profile_completion/profile_completion_progress.dart';
import '../controller/avatar_controller.dart';
import '../widgets/height_picker.dart';
import '../widgets/weight_picker.dart';
import '../widgets/avatar_display.dart';

class AvatarSelector extends GetView<AvatarController> {
  final int selectedGender;
  const AvatarSelector({super.key, required this.selectedGender});

  @override
  Widget build(BuildContext context) {
    controller.hydrateFromPrefs();

    final mq = MediaQuery.of(context);
    final w = mq.size.width;
    final h = mq.size.height;
    final hPad = (w * 0.05).clamp(12.0, 28.0);
    final titleSize = (w * 0.055).clamp(18.0, 24.0);
    final topGap = (h * 0.012).clamp(4.0, 12.0);
    final midGap = (h * 0.018).clamp(8.0, 16.0);

    return Scaffold(
      backgroundColor: ProfileFlowTheme.pageBackground(context),
      body: ProfileFlowBody(
        extraTop: 4,
        padding: EdgeInsets.symmetric(horizontal: hPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: topGap),
            Text(
              'Select Your Height & Weight',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: titleSize,
                fontWeight: FontWeight.w700,
                color: ProfileFlowTheme.headingText(context),
              ),
            ),
            Text(
              'Scroll to set your measurements',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: (w * 0.035).clamp(12.0, 15.0),
                fontWeight: FontWeight.w400,
                color: ProfileFlowTheme.mutedText(context),
              ),
            ),
            SizedBox(height: midGap),
            const Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  HeightPicker(),
                  Flexible(
                    flex: 2,
                    fit: FlexFit.loose,
                    child: Center(child: AvatarDisplay()),
                  ),
                  WeightPicker(),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: ProfileFlowDualNav(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 12),
                nextLabel: 'Next',
                onBack: () => ProfileCompletionNavigation.goBackFrom(
                      ProfileCompletionProgress.stepHeightWeight,
                    ),
                onNext: () async {
                  await ProfileCompletionProgress.markHeightWeightComplete(
                    heightCm: controller.heightValue.value,
                    weightKg: controller.weightValue.value,
                    genderIndex: controller.gender.value,
                  );
                  ProfileCompletionNavigation.goToStep(
                    ProfileCompletionProgress.stepBmi,
                    clearStack: true,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
