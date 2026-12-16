import 'package:flutter/material.dart';

import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../../styles/themes/app_colors.dart';

/// Theme-aware colors for custom routines (light + dark).
class CustomRoutineTheme {
  static bool isDark(BuildContext context) =>
      HomeScreenTheme.isDark(context);

  static Color pageBackground(BuildContext context) =>
      HomeScreenTheme.pageBackground(context);

  static Color contentCanvas(BuildContext context) =>
      HomeScreenTheme.contentCanvas(context);

  static Color cardSurface(BuildContext context) =>
      HomeScreenTheme.cardSurface(context);

  static Color elevatedSurface(BuildContext context) =>
      HomeScreenTheme.elevatedSurface(context);

  static Color accentSurface(BuildContext context) =>
      HomeScreenTheme.accentSurface(context);

  static Color headingText(BuildContext context) =>
      HomeScreenTheme.headingText(context);

  static Color bodyText(BuildContext context) =>
      HomeScreenTheme.bodyText(context);

  static Color mutedText(BuildContext context) =>
      HomeScreenTheme.mutedText(context);

  static Color subtleText(BuildContext context) =>
      HomeScreenTheme.subtleText(context);

  static Color detailPrimary(BuildContext context) =>
      HomeScreenTheme.detailPrimary(context);

  /// Brand accent for icons, sliders, chips — not body/label copy.
  static Color accent(BuildContext context) =>
      isDark(context) ? AppColors.lavenderPurple : AppColors.deepIndigo;

  @Deprecated('Use accent() for icons; headingText/mutedText for labels')
  static Color primaryTeal(BuildContext context) => accent(context);

  static Color border(BuildContext context) =>
      HomeScreenTheme.border(context);

  static Color divider(BuildContext context) =>
      HomeScreenTheme.divider(context);

  static Color cardShadow(BuildContext context) =>
      HomeScreenTheme.cardShadow(context);

  static Color shimmerBase(BuildContext context) =>
      HomeScreenTheme.shimmerBase(context);

  static Color shimmerHighlight(BuildContext context) =>
      HomeScreenTheme.shimmerHighlight(context);

  static List<Color> pageGradient(BuildContext context) {
    if (isDark(context)) {
      return [
        const Color(0xFF121212),
        const Color(0xFF1A1A1A),
      ];
    }
    return [AppColors.grey100, AppColors.white];
  }

  static List<Color> cardGradient(BuildContext context) {
    if (isDark(context)) {
      return [
        HomeScreenTheme.elevatedSurface(context),
        HomeScreenTheme.cardSurface(context),
      ];
    }
    return [AppColors.white, AppColors.grey100];
  }

  static List<Color> bottomFadeGradient(BuildContext context) {
    final base = contentCanvas(context);
    return [base.withValues(alpha: 0), base];
  }
}
