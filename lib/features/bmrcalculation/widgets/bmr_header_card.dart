import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/profile_flow_theme.dart';

class BMRHeaderCard extends StatelessWidget {
  const BMRHeaderCard({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 700;
    final isVerySmallScreen = size.height < 650;

    final isDark = ProfileFlowTheme.isDark(context);
    final accent = isDark ? AppColors.teal400 : AppColors.teal700;
    final radius = isSmallScreen ? 16.0 : 20.0;

    final iconBox = isVerySmallScreen
        ? 56.0
        : isSmallScreen
            ? 62.0
            : 70.0;
    final iconSize = isVerySmallScreen
        ? 28.0
        : isSmallScreen
            ? 31.0
            : 34.0;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: ProfileFlowTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: ProfileFlowTheme.border(context)),
        boxShadow: [
          BoxShadow(
            color: ProfileFlowTheme.cardShadow(context),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Soft tinted gradient overlay
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accent.withValues(alpha: isDark ? 0.20 : 0.12),
                    accent.withValues(alpha: 0.02),
                  ],
                ),
              ),
            ),
          ),
          // Decorative circles
          Positioned(
            top: -30,
            right: -24,
            child: _Bubble(size: 100, color: accent.withValues(alpha: 0.10)),
          ),
          Positioned(
            bottom: -36,
            left: -28,
            child: _Bubble(size: 110, color: accent.withValues(alpha: 0.08)),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 16 : 20,
              vertical: isVerySmallScreen
                  ? 16
                  : isSmallScreen
                      ? 18
                      : 22,
            ),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  // Glowing icon
                  Container(
                    width: iconBox,
                    height: iconBox,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: 0.15),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.25),
                          blurRadius: 18,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.favorite_rounded,
                      size: iconSize,
                      color: accent,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 10 : 14),
                  Text(
                    'Basal Metabolic Rate',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: isVerySmallScreen
                          ? 18
                          : isSmallScreen
                              ? 20
                              : 22,
                      fontWeight: FontWeight.w700,
                      color: ProfileFlowTheme.headingText(context),
                      height: 1.2,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 4 : 6),
                  Text(
                    "Your body's daily calorie needs at rest",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: isVerySmallScreen
                          ? 11
                          : isSmallScreen
                              ? 12
                              : 13,
                      color: ProfileFlowTheme.mutedText(context),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 10 : 14),
                  // Info chip
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.local_fire_department_rounded,
                            size: 15, color: accent),
                        const SizedBox(width: 6),
                        Text(
                          'Calories burned at complete rest',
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
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final double size;
  final Color color;
  const _Bubble({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}