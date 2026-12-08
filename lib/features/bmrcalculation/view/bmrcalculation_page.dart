import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../widgets/safe_area/profile_flow_body.dart';
import '../controller/bmrcontroller.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/auth/token_storage.dart';
import '../service/api_service.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../widgets/metrics_row.dart';
import '../widgets/dob_selection_card.dart';
import '../widgets/bmr_placeholder.dart';
import '../widgets/bmr_result_card.dart';
import '../widgets/bmr_page_heading.dart';
import '../widgets/calculate_bmr_button.dart';

class BMRCalculationPage extends StatelessWidget {
  final double heightValue;
  final double weightValue;
  final int selectedGender;

  const BMRCalculationPage({
    super.key,
    required this.heightValue,
    required this.weightValue,
    required this.selectedGender,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<BMRController>();
    controller.syncInputsFromProgress();

    final api = Get.find<APIClient>();
    final tokens = Get.find<TokenStorage>();
    final service = BMRService(apiClient: api, tokens: tokens);

    const horizontalPadding = 16.0;

    return Scaffold(
      backgroundColor: ProfileFlowTheme.pageBackground(context),
      body: ProfileFlowBody(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  8,
                  horizontalPadding,
                  16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const BMRPageHeading(),
                    DOBSelectionCard(
                      controller: controller,
                      onTap: () => _showDatePicker(context, controller),
                    ),
                    const SizedBox(height: 20),
                    MetricsRow(
                      heightValue: heightValue,
                      weightValue: weightValue,
                      selectedGender: selectedGender,
                    ),
                    const SizedBox(height: 24),
                    Obx(() {
                      final bmr = controller.model.bmr.value;
                      if (bmr == 0.0) return const BMRPlaceholder();
                      return BMRResultCard(bmr: bmr);
                    }),
                  ],
                ),
              ),
            ),
            CalculateBMRButton(
              controller: controller,
              service: service,
            ),
          ],
        ),
      ),
    );
  }

  void _showDatePicker(BuildContext context, BMRController controller) {
    DateTime dOnly(DateTime d) => DateTime(d.year, d.month, d.day);
    final today = dOnly(DateTime.now());
    final minDate = DateTime(today.year - 120, today.month, today.day);
    final maxDate = DateTime(today.year - 1, today.month, today.day);

    DateTime current = dOnly(controller.selectedDateOfBirth.value ?? maxDate);
    if (current.isBefore(minDate)) current = minDate;
    if (current.isAfter(maxDate)) current = maxDate;

    showCupertinoModalPopup<DateTime>(
      context: context,
      barrierColor: const Color(0xB3000000),
      builder: (_) => CupertinoPopupSurface(
        isSurfacePainted: true,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 340,
            child: Column(
              children: [
                Expanded(
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    backgroundColor: CupertinoColors.systemBackground,
                    initialDateTime: current,
                    minimumDate: minDate,
                    maximumDate: maxDate,
                    onDateTimeChanged: (d) => current = dOnly(d),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: CupertinoButton.filled(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      onPressed: () {
                        controller.onDateOfBirthSelected(current);
                        Navigator.of(context).pop(current);
                      },
                      child: const Text('OK'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}