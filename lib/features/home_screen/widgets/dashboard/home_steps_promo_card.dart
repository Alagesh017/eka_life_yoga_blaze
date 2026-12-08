import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../view/helpers/home_activity_navigation.dart';
import '../../view/helpers/home_promo_card_assets.dart';
import '../../view/helpers/home_screen_theme.dart';

/// Step counter home card — glass stat panel + CTA (not yoga play-button style).
class HomeStepsPromoCard extends StatelessWidget {
  static const _accent = Color(0xFF00A8C8);
  static const _accentDark = Color(0xFF00E5FF);
  static const _height = 200.0;

  final int stepsToday;

  const HomeStepsPromoCard({super.key, required this.stepsToday});

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    final accent = isDark ? _accentDark : _accent;
    final stepsText = stepsToday > 0 ? '$stepsToday' : '—';
    final titleColor = isDark ? Colors.white : AppColors.headingColor;
    final subtitleColor =
        isDark ? Colors.white.withValues(alpha: 0.85) : AppColors.grey600;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Material(
        elevation: isDark ? 4 : 0,
        shadowColor: accent.withValues(alpha: isDark ? 0.25 : 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: HomeScreenTheme.lightThemeCardBorder(context),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => HomeActivityNavigation.openSteps(context),
          child: SizedBox(
            height: _height,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  HomePromoCardAssets.steps(context),
                  fit: BoxFit.cover,
                  alignment: Alignment.centerLeft,
                  errorBuilder: (_, __, ___) => Container(
                    color: isDark
                        ? const Color(0xFF0A1628)
                        : AppColors.grey100,
                  ),
                ),
                if (isDark)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Colors.black.withValues(alpha: 0.15),
                          Colors.black.withValues(alpha: 0.55),
                          Colors.black.withValues(alpha: 0.82),
                        ],
                        stops: const [0.35, 0.62, 1.0],
                      ),
                    ),
                  )
                else
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.0),
                          Colors.white.withValues(alpha: 0.35),
                          Colors.white.withValues(alpha: 0.72),
                        ],
                        stops: const [0.4, 0.65, 1.0],
                      ),
                    ),
                  ),
                Positioned(
                  right: 14,
                  top: 14,
                  bottom: 14,
                  width: 168,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: accent.withValues(alpha: isDark ? 0.45 : 0.35),
                          ),
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : Colors.white.withValues(alpha: 0.88),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TODAY',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: accent,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              stepsText,
                              style: GoogleFonts.oswald(
                                fontSize: 36,
                                fontWeight: FontWeight.w600,
                                height: 1,
                                color: titleColor,
                              ),
                            ),
                            Text(
                              'steps',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: subtitleColor,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _ctaChip(
                              label: 'Open tracker',
                              icon: Icons.directions_walk_rounded,
                              accent: accent,
                              isDark: isDark,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _ctaChip({
    required String label,
    required IconData icon,
    required Color accent,
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: isDark ? 0.65 : 0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : AppColors.headingColor,
            ),
          ),
        ],
      ),
    );
  }
}
