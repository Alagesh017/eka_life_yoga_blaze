import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/profile_flow_theme.dart';
import 'bmr_metric_card.dart';
import 'age_metric_card.dart';

class MetricsGrid extends StatelessWidget {
  final double heightValue;
  final double weightValue;
  final int selectedGender;

  const MetricsGrid({
    super.key,
    required this.heightValue,
    required this.weightValue,
    required this.selectedGender,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 700;
    final isVerySmallScreen = size.height < 650;
    final gridSpacing = isVerySmallScreen
        ? 8.0
        : isSmallScreen
            ? 10.0
            : 12.0;
    final aspectRatio = isVerySmallScreen
        ? 1.8
        : isSmallScreen
            ? 1.7
            : 1.6;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Your Metrics",
          style: GoogleFonts.poppins(
            fontSize: isVerySmallScreen
                ? 13
                : isSmallScreen
                    ? 14
                    : 15,
            fontWeight: FontWeight.w700,
            color: ProfileFlowTheme.headingText(context),
          ),
        ),
        SizedBox(height: isSmallScreen ? 8 : 10),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: gridSpacing,
          crossAxisSpacing: gridSpacing,
          childAspectRatio: aspectRatio,
          children: [
            BMRMetricCard(
              icon: Icons.straighten_rounded,
              label: "Height",
              value: heightValue.toStringAsFixed(1),
              unit: "cm",
              color: AppColors.blue,
            ),
            BMRMetricCard(
              icon: Icons.monitor_weight_rounded,
              label: "Weight",
              value: weightValue.toStringAsFixed(1),
              unit: "kg",
              color: AppColors.purple,
            ),
            BMRMetricCard(
              icon: selectedGender == 1
                  ? Icons.male_rounded
                  : Icons.female_rounded,
              label: "Gender",
              value: selectedGender == 1 ? "Male" : "Female",
              unit: "",
              color: selectedGender == 1 ? AppColors.teal700 : AppColors.pink,
            ),
            const AgeMetricCard(),
          ],
        ),
      ],
    );
  }
}
