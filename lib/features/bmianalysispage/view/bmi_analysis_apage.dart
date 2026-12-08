import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../widgets/safe_area/profile_flow_body.dart';
import '../../../widgets/buttons/profile_flow_dual_nav.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../../profile_completion/navigation/profile_completion_navigation.dart';
import '../../profile_completion/profile_completion_progress.dart';
import '../controller/bmi_controller.dart';
import '../widgets/bmi_display_card.dart';
import '../widgets/bmi_page_heading.dart';
import '../widgets/bmi_severity_slider.dart';

class BMIAnalysisPage extends GetView<BMIController> {
  final double heightValue;
  final double weightValue;
  final int selectedGender;

  const BMIAnalysisPage({
    super.key,
    required this.heightValue,
    required this.weightValue,
    required this.selectedGender,
  });

  @override
  Widget build(BuildContext context) {
    controller.syncInputs(
      heightCm: ProfileCompletionProgress.heightCm(),
      weightKg: ProfileCompletionProgress.weightKg(),
      genderVal: ProfileCompletionProgress.genderIndex(),
    );

    final mq = MediaQuery.of(context);
    final w = mq.size.width;
    final hPad = (w * 0.05).clamp(16.0, 32.0);

    return Scaffold(
      backgroundColor: ProfileFlowTheme.pageBackground(context),
      body: ProfileFlowBody(
        extraTop: 6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 16),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BmiPageHeading(),
                        BMIWidget(),
                        SizedBox(height: 20),
                        BMISeveritySlider(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 12),
                child: ProfileFlowDualNav(
                  padding: EdgeInsets.zero,
                  nextLabel: 'Next',
                  onBack: () => ProfileCompletionNavigation.goBackFrom(
                        ProfileCompletionProgress.stepBmi,
                      ),
                  onNext: () async {
                    await controller.saveBMI();
                    await ProfileCompletionProgress.markBmiComplete();
                    ProfileCompletionNavigation.goToStep(
                      ProfileCompletionProgress.stepSelectDays,
                      clearStack: true,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
