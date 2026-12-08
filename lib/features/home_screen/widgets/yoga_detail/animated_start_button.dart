import '../../../../styles/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../view/helpers/home_screen_theme.dart';

class AnimatedStartButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;

  const AnimatedStartButton({
    required this.onPressed,
    this.label = 'Start Yoga',
    super.key,
  });

  static double reservedHeight(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return 92 + bottomInset;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    final fillColor = HomeScreenTheme.elevatedSurface(context);
    final foreground = HomeScreenTheme.primaryText(context);

    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(50),
        child: Ink(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(50),
            gradient: AppColors.ctaBorderGradient,
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? AppColors.black.withValues(alpha: 0.45)
                    : AppColors.teal700.withValues(alpha: 0.22),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.all(2.5),
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 28),
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: BorderRadius.circular(47),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: foreground,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
