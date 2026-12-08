import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';

class BMRResultCard extends StatelessWidget {
  final double bmr;

  const BMRResultCard({
    super.key,
    required this.bmr,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 700;
    final isVerySmallScreen = size.height < 650;

    return Container(
      padding: EdgeInsets.all(isVerySmallScreen
          ? 14
          : isSmallScreen
              ? 18
              : 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.teal700, AppColors.teal500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(isSmallScreen ? 14 : 16),
        boxShadow: [
          BoxShadow(
            color: AppColors.teal700.withValues(alpha: 0.4),
            blurRadius: isSmallScreen ? 14 : 16,
            offset: Offset(0, isSmallScreen ? 5 : 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(isVerySmallScreen
                ? 8
                : isSmallScreen
                    ? 10
                    : 11),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.local_fire_department_rounded,
              color: AppColors.white,
              size: isVerySmallScreen
                  ? 24
                  : isSmallScreen
                      ? 28
                      : 30,
            ),
          ),
          SizedBox(
              height: isVerySmallScreen
                  ? 10
                  : isSmallScreen
                      ? 12
                      : 14),
          Text(
            "Your Daily BMR",
            style: GoogleFonts.poppins(
              fontSize: isVerySmallScreen
                  ? 12
                  : isSmallScreen
                      ? 13
                      : 14,
              fontWeight: FontWeight.w600,
              color: AppColors.white.withValues(alpha: 0.9),
            ),
          ),
          SizedBox(height: isSmallScreen ? 6 : 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                bmr.toStringAsFixed(0),
                style: GoogleFonts.poppins(
                  fontSize: isVerySmallScreen
                      ? 36
                      : isSmallScreen
                          ? 40
                          : 44,
                  fontWeight: FontWeight.w900,
                  color: AppColors.white,
                  height: 1,
                  letterSpacing: -1,
                ),
              ),
              SizedBox(width: isSmallScreen ? 6 : 8),
              Padding(
                padding: EdgeInsets.only(bottom: isSmallScreen ? 6 : 7),
                child: Text(
                  "kcal/day",
                  style: GoogleFonts.poppins(
                    fontSize: isVerySmallScreen
                        ? 12
                        : isSmallScreen
                            ? 13
                            : 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.white.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(
              height: isVerySmallScreen
                  ? 10
                  : isSmallScreen
                      ? 12
                      : 14),
        ],
      ),
    );
  }
}
