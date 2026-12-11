import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';
import 'initials_avatar.dart';
import 'stat_chip.dart';

class TopPerformerCard extends StatelessWidget {
  final Map<String, dynamic> player;
  final int rank;
  final bool isCurrentUser;
  final double screenWidth;
  final bool isCompact;

  const TopPerformerCard({
    super.key,
    required this.player,
    required this.rank,
    required this.isCurrentUser,
    required this.screenWidth,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color accentColor;
    final IconData medalIcon;
    final String rankLabel;

    switch (rank) {
      case 1:
        accentColor = AppColors.medalGold;
        medalIcon = Icons.emoji_events_rounded;
        rankLabel = '🏆 Champion';
        break;
      case 2:
        accentColor = AppColors.medalSilver;
        medalIcon = Icons.military_tech_rounded;
        rankLabel = '🥈 Runner-up';
        break;
      case 3:
        accentColor = AppColors.medalBronze;
        medalIcon = Icons.star_rounded;
        rankLabel = '🥉 Third Place';
        break;
      default:
        accentColor = AppColors.grey400;
        medalIcon = Icons.emoji_events_outlined;
        rankLabel = '#$rank';
    }

    // Staggered animation delays based on rank
    final animationDelay = rank == 1 ? 200 : (rank == 2 ? 350 : 500);

    return TweenAnimationBuilder<double>(
      key: ValueKey('card-$rank-${player['userId']}'),
      duration: Duration(milliseconds: animationDelay + 300),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, animValue, child) {
        return Transform.scale(
          scale: 0.8 + (0.2 * animValue),
          child: Opacity(
            opacity: animValue,
            child: child,
          ),
        );
      },
      child: Container(
        padding: EdgeInsets.all(screenWidth * (isCompact ? 0.03 : 0.04)),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.white,
              accentColor.withValues(alpha: 0.08),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: accentColor,
            width: rank == 1 ? 3 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: 0.25),
              blurRadius: rank == 1 ? 16 : 12,
              offset: const Offset(0, 4),
              spreadRadius: rank == 1 ? 1 : 0,
            ),
          ],
        ),
        child: isCompact
            ? _buildCompactContent(accentColor, medalIcon, rankLabel)
            : _buildFullContent(accentColor, medalIcon, rankLabel),
      ),
    );
  }

  Widget _buildFullContent(
      Color accentColor, IconData medalIcon, String rankLabel) {
    return Column(
      children: [
        // Rank Badge
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: screenWidth * 0.04,
            vertical: screenWidth * 0.015,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                accentColor,
                accentColor.withValues(alpha: 0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            rankLabel,
            style: GoogleFonts.poppins(
              fontSize: (screenWidth * 0.04).clamp(14.0, 18.0),
              fontWeight: FontWeight.w800,
              color: AppColors.white,
            ),
          ),
        ),
        SizedBox(height: screenWidth * 0.03),
        // Avatar
        InitialsAvatar(
          name: player['userName']?.toString() ?? '',
          radius: screenWidth * 0.12,
          borderColor: isCurrentUser ? AppColors.orange : accentColor,
        ),
        SizedBox(height: screenWidth * 0.02),
        // Name
        Text(
          player['userName']?.toString() ?? 'Unknown',
          style: GoogleFonts.poppins(
            fontSize: (screenWidth * 0.045).clamp(16.0, 20.0),
            fontWeight: FontWeight.w700,
            color: AppColors.teal800,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: screenWidth * 0.03),
        // Stats Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Flexible(
              child: StatChip(
                icon: Icons.local_fire_department_rounded,
                value: ((player['calories'] as num?) ?? 0).toStringAsFixed(2),
                label: 'Calories',
                color: AppColors.orange,
                screenWidth: screenWidth,
              ),
            ),
            Flexible(
              child: StatChip(
                icon: Icons.verified_rounded,
                value:
                    '${((player['accuracy'] as num?) ?? 0).toStringAsFixed(0)}%',
                label: 'Accuracy',
                color: AppColors.teal600,
                screenWidth: screenWidth,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompactContent(
      Color accentColor, IconData medalIcon, String rankLabel) {
    return Column(
      children: [
        // Rank with Medal
        Container(
          padding: EdgeInsets.all(screenWidth * 0.02),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                accentColor,
                accentColor.withValues(alpha: 0.8),
              ],
            ),
            shape: BoxShape.circle,
          ),
          child: Icon(
            medalIcon,
            color: AppColors.white,
            size: screenWidth * 0.08,
          ),
        ),
        SizedBox(height: screenWidth * 0.02),
        // Avatar
        InitialsAvatar(
          name: player['userName']?.toString() ?? '',
          radius: screenWidth * 0.08,
          borderColor: isCurrentUser ? AppColors.orange : accentColor,
        ),
        SizedBox(height: screenWidth * 0.015),
        // Name
        Text(
          player['userName']?.toString() ?? 'Unknown',
          style: GoogleFonts.poppins(
            fontSize: (screenWidth * 0.032).clamp(11.0, 14.0),
            fontWeight: FontWeight.w700,
            color: AppColors.teal800,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: screenWidth * 0.02),
        // Calories
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_fire_department_rounded,
              size: screenWidth * 0.04,
              color: AppColors.orange,
            ),
            SizedBox(width: screenWidth * 0.01),
            Text(
              ((player['calories'] as num?) ?? 0).toStringAsFixed(2),
              style: GoogleFonts.poppins(
                fontSize: (screenWidth * 0.035).clamp(12.0, 15.0),
                fontWeight: FontWeight.w700,
                color: AppColors.teal800,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
