import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../controller/bmi_controller.dart';

class BMIWidget extends GetView<BMIController> {
  const BMIWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final titleSize = (w * 0.065).clamp(20.0, 30.0);
    final valueSize = (w * 0.12).clamp(40.0, 56.0);
    final badgeSize = (w * 0.05).clamp(16.0, 22.0);

    return Obx(() {
      final value = controller.state.bmi.value;
      final category = controller.state.bmiCategory.value;
      final color =
          (controller.state.categoryColor.value as Color?) ?? AppColors.teal400;

      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: w * 0.06,
          vertical: w * 0.06,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: ProfileFlowTheme.heroBannerGradient(context),
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: ProfileFlowTheme.cardShadow(context),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              'Your BMI',
              style: GoogleFonts.poppins(
                fontSize: titleSize,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
            Text(
              value.toStringAsFixed(1),
              style: GoogleFonts.poppins(
                fontSize: valueSize,
                fontWeight: FontWeight.w800,
                color: AppColors.white70,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                category,
                style: GoogleFonts.poppins(
                  fontSize: badgeSize,
                  fontWeight: FontWeight.w600,
                  color: _getTextColorForBackground(color),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  // Helper method to determine text color based on background color
  // Returns dark color for light backgrounds (yellow, green) and white for dark backgrounds
  Color _getTextColorForBackground(Color backgroundColor) {
    // Calculate luminance of the background color
    // Luminance ranges from 0 (darkest) to 1 (lightest)
    final luminance = backgroundColor.computeLuminance();

    // If background is light (luminance > 0.5), use dark text
    // If background is dark (luminance <= 0.5), use white text
    if (luminance > 0.5) {
      // For yellow and other light colors, use dark text
      return AppColors.black90;
    } else {
      // For orange, red, and other dark colors, use white text
      return AppColors.white;
    }
  }
}
