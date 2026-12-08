import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../view/helpers/home_activity_navigation.dart';
import '../../view/helpers/home_promo_card_assets.dart';
import '../../view/helpers/home_screen_theme.dart';

/// Meditation home banner — headline + button on the art (no glass panel).
class HomeMeditationPromoCard extends StatelessWidget {
  static const _accentDark = Color(0xFF9EFF00);
  static const _accentLight = Color(0xFF3D8B2E);
  static const _height = 200.0;

  const HomeMeditationPromoCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    final accent = isDark ? _accentDark : _accentLight;
    final titleColor = isDark ? Colors.white : AppColors.headingColor;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Material(
        elevation: isDark ? 4 : 0,
        shadowColor: accent.withValues(alpha: isDark ? 0.2 : 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: HomeScreenTheme.lightThemeCardBorder(context),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => HomeActivityNavigation.openMeditation(context),
          child: SizedBox(
            height: _height,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  HomePromoCardAssets.meditation(context),
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                  errorBuilder: (_, __, ___) => Container(
                    color: isDark
                        ? const Color(0xFF12081F)
                        : AppColors.grey100,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: isDark
                          ? [
                              Colors.black.withValues(alpha: 0.72),
                              Colors.black.withValues(alpha: 0.35),
                              Colors.transparent,
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.92),
                              Colors.white.withValues(alpha: 0.45),
                              Colors.transparent,
                            ],
                      stops: const [0.0, 0.45, 0.85],
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  top: 0,
                  bottom: 0,
                  width: 200,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Calm your mind',
                        style: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                          letterSpacing: -0.3,
                          color: titleColor,
                          shadows: isDark
                              ? [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.5),
                                    blurRadius: 10,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Breathe. Reset. Feel light.',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                          color: accent,
                          shadows: isDark
                              ? [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    blurRadius: 8,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _beginButton(accent: accent, isDark: isDark),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _beginButton({required Color accent, required bool isDark}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: isDark ? Colors.black : Colors.white,
        border: Border.all(
          color: accent,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Begin session',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            Icons.arrow_forward_rounded,
            size: 18,
            color: accent,
          ),
        ],
      ),
    );
  }
}
