import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import 'rank_indicator.dart';

class PlayerListItem extends StatelessWidget {
  final Map<String, dynamic> player;
  final bool isCurrentUser;
  final double baseTextSize;
  final double? screenWidth;

  const PlayerListItem({
    super.key,
    required this.player,
    required this.isCurrentUser,
    required this.baseTextSize,
    this.screenWidth,
  });

  @override
  Widget build(BuildContext context) {
    final width = screenWidth ?? MediaQuery.of(context).size.width;
    final rank = player['rank'] as int? ?? 0;
    final isDark = HomeScreenTheme.isDark(context);

    return Container(
      margin: EdgeInsets.only(bottom: width * 0.03),
      child: Material(
        color: AppColors.transparent,
        borderRadius: BorderRadius.circular(20),
        elevation: isCurrentUser ? 12 : 6,
        shadowColor: isCurrentUser
            ? AppColors.primaryColor.withValues(alpha: 0.4)
            : AppColors.black.withValues(alpha: 0.15),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: EdgeInsets.all(width * 0.04),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isCurrentUser
                      ? [
                          AppColors.primaryColor.withValues(alpha: 0.95),
                          AppColors.teal600.withValues(alpha: 0.9),
                        ]
                      : isDark
                          ? [
                              const Color(0xFF2A2A2A).withValues(alpha: 0.95),
                              const Color(0xFF1E1E1E).withValues(alpha: 0.9),
                            ]
                          : [
                              AppColors.white.withValues(alpha: 0.95),
                              AppColors.white.withValues(alpha: 0.85),
                            ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isCurrentUser
                      ? AppColors.teal800.withValues(alpha: 0.7)
                      : (isDark
                          ? AppColors.teal700.withValues(alpha: 0.35)
                          : AppColors.teal200.withValues(alpha: 0.4)),
                  width: isCurrentUser ? 2.5 : 1.5,
                ),
              ),
              child: Row(
                children: [
                  RankIndicator(
                    rank: rank,
                    screenWidth: width,
                    isTopThree: rank <= 3,
                  ),
                  SizedBox(width: width * 0.035),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          player['userName']?.toString() ?? 'Player',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w700,
                            color: isCurrentUser
                                ? AppColors.white
                                : HomeScreenTheme.headingText(context),
                            fontSize: (width * 0.035).clamp(12.0, 15.0),
                            letterSpacing: 0.3,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                        SizedBox(height: width * 0.015),
                        Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: (isCurrentUser
                                    ? AppColors.white
                                    : AppColors.teal100)
                                .withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: ((player['accuracy'] as num?) ?? 0) / 100,
                              backgroundColor: AppColors.transparent,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isCurrentUser
                                    ? AppColors.white
                                    : AppColors.teal700,
                              ),
                              minHeight: 8,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: width * 0.04),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.035,
                      vertical: width * 0.025,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isCurrentUser
                            ? [
                                AppColors.white.withValues(alpha: 0.25),
                                AppColors.white.withValues(alpha: 0.15),
                              ]
                            : [
                                AppColors.orange.withValues(alpha: 0.15),
                                AppColors.orange.withValues(alpha: 0.08),
                              ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color:
                            (isCurrentUser ? AppColors.white : AppColors.orange)
                                .withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              color: isCurrentUser
                                  ? AppColors.white
                                  : AppColors.orange,
                              size: width * 0.035,
                            ),
                            SizedBox(width: width * 0.01),
                            Text(
                              ((player['calories'] as num?) ?? 0).toStringAsFixed(1),
                              style: GoogleFonts.poppins(
                                color: isCurrentUser
                                    ? AppColors.white
                                    : AppColors.orange,
                                fontWeight: FontWeight.w800,
                                fontSize: (width * 0.033).clamp(11.0, 14.0),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: width * 0.008),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: width * 0.02,
                            vertical: width * 0.008,
                          ),
                          decoration: BoxDecoration(
                            color: (isCurrentUser
                                    ? AppColors.white
                                    : AppColors.teal700)
                                .withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${((player['accuracy'] as num?) ?? 0).toStringAsFixed(1)}%',
                            style: GoogleFonts.poppins(
                              color: isCurrentUser
                                  ? AppColors.white
                                  : AppColors.teal800,
                              fontSize: (width * 0.028).clamp(9.0, 12.0),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
