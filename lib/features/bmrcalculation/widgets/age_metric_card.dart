import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../controller/bmrcontroller.dart';

class AgeMetricCard extends StatelessWidget {
  const AgeMetricCard({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 700;
    final isVerySmallScreen = size.height < 650;
    final controller = Get.find<BMRController>();

    return Obx(() {
      final age = controller.selectedAge.value;
      return Container(
        padding: EdgeInsets.all(isVerySmallScreen
            ? 10
            : isSmallScreen
                ? 11
                : 12),
        decoration: BoxDecoration(
          color: ProfileFlowTheme.cardSurface(context),
          borderRadius: BorderRadius.circular(isSmallScreen ? 12 : 14),
          border: Border.all(
            color: age > 0
                ? AppColors.green.withValues(alpha: 0.2)
                : ProfileFlowTheme.border(context),
            width: isSmallScreen ? 1.5 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: (age > 0 ? AppColors.green : AppColors.grey300)
                  .withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(isVerySmallScreen
                  ? 3
                  : isSmallScreen
                      ? 4
                      : 5),
              decoration: BoxDecoration(
                color: (age > 0 ? AppColors.green : AppColors.grey300)
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(isSmallScreen ? 6 : 7),
              ),
              child: Icon(
                Icons.cake_rounded,
                color: age > 0 ? AppColors.green : AppColors.grey600,
                size: isVerySmallScreen
                    ? 14
                    : isSmallScreen
                        ? 16
                        : 18,
              ),
            ),
            SizedBox(
                height: isVerySmallScreen
                    ? 3
                    : isSmallScreen
                        ? 4
                        : 5),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Age",
                  style: GoogleFonts.poppins(
                    fontSize: isVerySmallScreen
                        ? 8
                        : isSmallScreen
                            ? 9
                            : 10,
                    color: ProfileFlowTheme.mutedText(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  age > 0 ? "$age" : "—",
                  style: GoogleFonts.poppins(
                    fontSize: isVerySmallScreen
                        ? 14
                        : isSmallScreen
                            ? 15
                            : 16,
                    color: age > 0 ? AppColors.green : AppColors.grey400,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                if (age > 0)
                  Text(
                    "years",
                    style: GoogleFonts.poppins(
                      fontSize: isVerySmallScreen
                          ? 7
                          : isSmallScreen
                              ? 8
                              : 9,
                      color: ProfileFlowTheme.mutedText(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    });
  }
}
