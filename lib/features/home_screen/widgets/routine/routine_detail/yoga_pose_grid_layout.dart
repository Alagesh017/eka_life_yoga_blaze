import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../view/helpers/home_screen_theme.dart';

class YogaPoseGridLayout {
  static const double horizontalPadding = 16;
  static const double gridSpacing = 12;
  static const double gridTopGap = 6;

  static int crossAxisCount(BuildContext context) => 2;

  static double childAspectRatio(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cellWidth =
        (width - horizontalPadding * 2 - gridSpacing) / 2;
    const libraryCardHeight = 118.0;
    return cellWidth / libraryCardHeight;
  }

  static SliverGridDelegate gridDelegate(BuildContext context) {
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      mainAxisSpacing: gridSpacing,
      crossAxisSpacing: gridSpacing,
      childAspectRatio: childAspectRatio(context),
    );
  }
}

class TodayYogaPosesSectionHeader extends StatelessWidget {
  const TodayYogaPosesSectionHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = HomeScreenTheme.detailPrimary(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        YogaPoseGridLayout.horizontalPadding,
        4,
        YogaPoseGridLayout.horizontalPadding,
        2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.self_improvement, color: accent, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Pose Tracker & Library',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: HomeScreenTheme.bodyText(context),
                letterSpacing: -0.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
