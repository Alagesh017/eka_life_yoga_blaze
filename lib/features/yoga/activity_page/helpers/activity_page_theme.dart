import 'package:flutter/material.dart';

import '../../../home_screen/view/helpers/home_screen_theme.dart';
import '../../../../styles/themes/app_colors.dart';

/// Theme-aware colors for yoga activity page (light + dark).
class ActivityPageTheme {
  static bool isDark(BuildContext context) =>
      HomeScreenTheme.isDark(context);

  static Color pageBackground(BuildContext context) =>
      HomeScreenTheme.pageBackground(context);

  static Color cardSurface(BuildContext context) =>
      HomeScreenTheme.cardSurface(context);

  static Color elevatedSurface(BuildContext context) =>
      HomeScreenTheme.elevatedSurface(context);

  static Color statCardSurface(BuildContext context) =>
      HomeScreenTheme.statCardSurface(context);

  static Color accentSurface(BuildContext context) =>
      HomeScreenTheme.accentSurface(context);

  static Color bodyText(BuildContext context) =>
      HomeScreenTheme.bodyText(context);

  static Color mutedText(BuildContext context) =>
      HomeScreenTheme.mutedText(context);

  static Color subtleText(BuildContext context) =>
      HomeScreenTheme.subtleText(context);

  static Color headingText(BuildContext context) =>
      HomeScreenTheme.headingText(context);

  static Color detailPrimary(BuildContext context) =>
      HomeScreenTheme.detailPrimary(context);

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

  static List<Color> cardGradient(BuildContext context) {
    if (isDark(context)) {
      return [
        HomeScreenTheme.elevatedSurface(context),
        HomeScreenTheme.cardSurface(context),
      ];
    }
    return [AppColors.white, AppColors.grey100];
  }

  static List<Color> headerPanelGradient(BuildContext context) {
    if (isDark(context)) {
      return [
        HomeScreenTheme.cardSurface(context),
        HomeScreenTheme.elevatedSurface(context),
      ];
    }
    return [AppColors.white, AppColors.grey100];
  }
}
