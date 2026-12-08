import 'package:flutter/material.dart';

import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../../styles/themes/app_button_theme.dart';
import '../../../styles/themes/app_colors.dart';

/// Theme-aware colors for step counter (light + dark), using [AppColors] only.
class StepCounterTheme {
  static bool isDark(BuildContext context) =>
      HomeScreenTheme.isDark(context);

  static Color pageBackground(BuildContext context) =>
      HomeScreenTheme.pageBackground(context);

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

  static Color primaryAccent(BuildContext context) =>
      AppButtonTheme.actionFill(
        isDark(context) ? Brightness.dark : Brightness.light,
      );

  static Color border(BuildContext context) =>
      HomeScreenTheme.border(context);

  static Color divider(BuildContext context) =>
      HomeScreenTheme.divider(context);

  static Color cardShadow(BuildContext context) =>
      HomeScreenTheme.cardShadow(context);

  static Color sheetSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF1E1E1E) : AppColors.white;

  static Color sheetHandle(BuildContext context) =>
      isDark(context) ? AppColors.grey600 : AppColors.grey300;

  static List<Color> heroGradient(BuildContext context, bool goalReached) {
    if (goalReached) {
      return [AppColors.greenBright, AppColors.green600];
    }
    if (isDark(context)) {
      return [AppColors.lavenderPurple, AppColors.deepIndigo];
    }
    return [AppColors.deepIndigo, AppColors.lavenderPurple];
  }
}
