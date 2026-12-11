import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import 'top_performer_card.dart';

class PodiumWidget extends StatelessWidget {
  final List<Map<String, dynamic>> topThree;
  final String? currentUserId;
  final double screenWidth;

  const PodiumWidget({
    super.key,
    required this.topThree,
    required this.currentUserId,
    required this.screenWidth,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, animValue, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - animValue)),
          child: Opacity(
            opacity: animValue,
            child: child,
          ),
        );
      },
      child: Container(
        margin: EdgeInsets.symmetric(
          horizontal: screenWidth * 0.04,
          vertical: screenWidth * 0.04,
        ),
        padding: EdgeInsets.all(screenWidth * 0.06),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [
                    const Color(0xFF2A2A2A).withValues(alpha: 0.95),
                    const Color(0xFF1A2E2D).withValues(alpha: 0.9),
                  ]
                : [
                    AppColors.white.withValues(alpha: 0.95),
                    AppColors.teal50.withValues(alpha: 0.9),
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.teal200.withValues(alpha: 0.5),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.teal800.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 8),
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          children: [
            // Header
            Row(
              children: [
                Icon(
                  Icons.emoji_events_rounded,
                  color: AppColors.medalGold,
                  size: screenWidth * 0.08,
                ),
                SizedBox(width: screenWidth * 0.03),
                Expanded(
                  child: Text(
                    'Top Performers',
                    style: GoogleFonts.poppins(
                      fontSize: (screenWidth * 0.055).clamp(18.0, 24.0),
                      fontWeight: FontWeight.w800,
                      color: AppColors.teal800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: screenWidth * 0.05),
            // Card-based layout
            Column(
              children: [
                // 1st Place - Large Card
                if (topThree.isNotEmpty)
                  TopPerformerCard(
                    player: topThree[0],
                    rank: 1,
                    isCurrentUser: topThree[0]['userId'] == currentUserId,
                    screenWidth: screenWidth,
                  ),
                SizedBox(height: screenWidth * 0.03),
                // 2nd and 3rd Place - Side by Side
                Row(
                  children: [
                    if (topThree.length > 1)
                      Expanded(
                        child: TopPerformerCard(
                          player: topThree[1],
                          rank: 2,
                          isCurrentUser: topThree[1]['userId'] == currentUserId,
                          screenWidth: screenWidth,
                          isCompact: true,
                        ),
                      ),
                    if (topThree.length > 1 && topThree.length > 2)
                      SizedBox(width: screenWidth * 0.03),
                    if (topThree.length > 2)
                      Expanded(
                        child: TopPerformerCard(
                          player: topThree[2],
                          rank: 3,
                          isCurrentUser: topThree[2]['userId'] == currentUserId,
                          screenWidth: screenWidth,
                          isCompact: true,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            SizedBox(height: screenWidth * 0.04),
          ],
        ),
      ),
    );
  }
}
