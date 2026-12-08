import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../controller/bmrcontroller.dart';

class DOBSelectionCard extends StatelessWidget {
  final BMRController controller;
  final VoidCallback onTap;

  const DOBSelectionCard({
    super.key,
    required this.controller,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 700;
    final isVerySmallScreen = size.height < 650;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Date of Birth",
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
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(isSmallScreen ? 12 : 14),
            onTap: onTap,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 12 : 14,
                vertical: isVerySmallScreen ? 12 : 14,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(isSmallScreen ? 12 : 14),
                border: Border.all(
                  color: ProfileFlowTheme.border(context),
                  width: 1.2,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(isVerySmallScreen
                        ? 6
                        : isSmallScreen
                            ? 8
                            : 9),
                    decoration: BoxDecoration(
                      color: AppColors.teal700.withValues(alpha: 0.1),
                      borderRadius:
                          BorderRadius.circular(isSmallScreen ? 8 : 10),
                    ),
                    child: Icon(
                      Icons.calendar_today_rounded,
                      color: AppColors.teal700,
                      size: isVerySmallScreen
                          ? 18
                          : isSmallScreen
                              ? 20
                              : 22,
                    ),
                  ),
                  SizedBox(width: isSmallScreen ? 10 : 12),
                  Expanded(
                    child: Obx(() {
                      final dob = controller.selectedDateOfBirth.value;
                      final displayText = dob == null
                          ? 'Select your date of birth'
                          : DateFormat('MMMM dd, yyyy').format(dob);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dob == null ? "Date of Birth" : "Born on",
                            style: GoogleFonts.poppins(
                              fontSize: isVerySmallScreen
                                  ? 10
                                  : isSmallScreen
                                      ? 11
                                      : 12,
                              color: ProfileFlowTheme.mutedText(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: isSmallScreen ? 1 : 2),
                          Text(
                            displayText,
                            style: GoogleFonts.poppins(
                              fontSize: isVerySmallScreen
                                  ? 12
                                  : isSmallScreen
                                      ? 13
                                      : 14,
                              color: dob == null
                                  ? ProfileFlowTheme.subtleText(context)
                                  : ProfileFlowTheme.headingText(context),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                  SizedBox(width: isSmallScreen ? 6 : 8),
                  Container(
                    padding: EdgeInsets.all(isSmallScreen ? 4 : 5),
                    decoration: BoxDecoration(
                      color: AppColors.teal700.withValues(alpha: 0.1),
                      borderRadius:
                          BorderRadius.circular(isSmallScreen ? 6 : 7),
                    ),
                    child: Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: AppColors.teal700,
                      size: isVerySmallScreen
                          ? 12
                          : isSmallScreen
                              ? 14
                              : 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: isSmallScreen ? 6 : 8),
        Obx(() {
          final hasAge = controller.selectedAge.value > 0;
          return Row(
            children: [
              Icon(
                hasAge
                    ? Icons.check_circle_rounded
                    : Icons.info_outline_rounded,
                size: isSmallScreen ? 14 : 16,
                color: hasAge ? AppColors.green : AppColors.orange,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  hasAge
                      ? "Age: ${controller.selectedAge.value} years"
                      : "Please select your date of birth",
                  style: GoogleFonts.poppins(
                    fontSize: isVerySmallScreen
                        ? 11
                        : isSmallScreen
                            ? 12
                            : 13,
                    color: hasAge ? AppColors.green : AppColors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}
