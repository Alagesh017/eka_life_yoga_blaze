import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';

class RankIndicator extends StatelessWidget {
  final int rank;
  final double screenWidth;
  final bool isTopThree;

  const RankIndicator({
    super.key,
    required this.rank,
    required this.screenWidth,
    this.isTopThree = false,
  });

  @override
  Widget build(BuildContext context) {
    final rankSize = isTopThree
        ? (screenWidth * 0.055).clamp(20.0, 28.0)
        : (screenWidth * 0.045).clamp(16.0, 22.0);
    final Color rankColor;
    final IconData? icon;

    switch (rank) {
      case 1:
        rankColor = AppColors.medalGold;
        icon = Icons.workspace_premium_rounded;
        break;
      case 2:
        rankColor = AppColors.medalSilver;
        icon = Icons.military_tech_rounded;
        break;
      case 3:
        rankColor = AppColors.medalBronze;
        icon = Icons.star_rounded;
        break;
      default:
        rankColor = AppColors.teal700;
        icon = null;
    }

    return Container(
      width: screenWidth * 0.11,
      padding: EdgeInsets.symmetric(
        vertical: screenWidth * 0.02,
        horizontal: screenWidth * 0.01,
      ),
      decoration: BoxDecoration(
        gradient: isTopThree
            ? LinearGradient(
                colors: [
                  rankColor.withValues(alpha: 0.2),
                  rankColor.withValues(alpha: 0.1),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              )
            : null,
        color: isTopThree ? null : AppColors.teal50.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: rankColor.withValues(alpha: isTopThree ? 0.4 : 0.3),
          width: isTopThree ? 2 : 1.5,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null)
            Icon(
              icon,
              color: rankColor,
              size: screenWidth * 0.045,
            ),
          if (icon != null) SizedBox(height: screenWidth * 0.005),
          Text(
            '$rank',
            style: GoogleFonts.poppins(
              color: rankColor,
              fontWeight: FontWeight.w900,
              fontSize: rankSize,
              height: 1.1,
              shadows: isTopThree
                  ? [
                      Shadow(
                        blurRadius: 6,
                        color: rankColor.withValues(alpha: 0.4),
                        offset: const Offset(0, 2),
                      )
                    ]
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
