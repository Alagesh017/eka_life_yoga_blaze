import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/profile_flow_theme.dart';

class BMRPlaceholder extends StatelessWidget {
  /// Optional: when provided, a "Select Date of Birth" button is shown.
  final VoidCallback? onSelectDob;

  const BMRPlaceholder({super.key, this.onSelectDob});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 700;
    final isVerySmallScreen = size.height < 650;

    final isDark = ProfileFlowTheme.isDark(context);
    const accent = AppColors.orange;
    final radius = isSmallScreen ? 16.0 : 20.0;

    final outer = isVerySmallScreen
        ? 72.0
        : isSmallScreen
            ? 80.0
            : 90.0;
    final inner = outer * 0.72;
    final iconSize = isVerySmallScreen
        ? 26.0
        : isSmallScreen
            ? 29.0
            : 32.0;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 16 : 20,
        vertical: isVerySmallScreen
            ? 18
            : isSmallScreen
                ? 22
                : 26,
      ),
      decoration: BoxDecoration(
        color: ProfileFlowTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.45 : 0.35),
          width: 1.5,
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: isDark ? 0.10 : 0.07),
            Colors.transparent,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.10 : 0.14),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Concentric rings icon
          Container(
            width: outer,
            height: outer,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.08),
            ),
            child: Container(
              width: inner,
              height: inner,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.16),
                border: Border.all(
                  color: accent.withValues(alpha: 0.35),
                  width: 1.5,
                ),
              ),
              child: Icon(
                Icons.cake_rounded,
                color: accent,
                size: iconSize,
              ),
            ),
          ),
          SizedBox(
            height: isVerySmallScreen
                ? 12
                : isSmallScreen
                    ? 14
                    : 18,
          ),
          Text(
            'BMR Not Calculated',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: isVerySmallScreen
                  ? 15
                  : isSmallScreen
                      ? 16.5
                      : 18,
              fontWeight: FontWeight.w700,
              color: ProfileFlowTheme.headingText(context),
            ),
          ),
          SizedBox(height: isSmallScreen ? 6 : 8),
          Text(
            'Please select your date of birth to calculate your Basal Metabolic Rate',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: isVerySmallScreen
                  ? 11.5
                  : isSmallScreen
                      ? 12.5
                      : 13.5,
              color: ProfileFlowTheme.mutedText(context),
              height: 1.5,
            ),
          ),
          SizedBox(height: isSmallScreen ? 12 : 16),
          if (onSelectDob != null)
            SizedBox(
              height: 44,
              child: ElevatedButton.icon(
                onPressed: onSelectDob,
                icon: const Icon(Icons.calendar_month_rounded, size: 18),
                label: Text(
                  'Select Date of Birth',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: accent,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_month_rounded,
                      size: 15, color: accent),
                  const SizedBox(width: 6),
                  Text(
                    'Date of birth required',
                    style: GoogleFonts.poppins(
                      fontSize: isSmallScreen ? 10.5 : 11.5,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}