import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';

/// Theme-aware colors for subscription screens (light + dark).
class SubscriptionTheme {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color scaffoldBackground(BuildContext context) =>
      isDark(context) ? const Color(0xFF121212) : AppColors.white;

  static Color cardSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF1E1E1E) : AppColors.white;

  static Color primaryText(BuildContext context) =>
      isDark(context) ? AppColors.white : AppColors.headingColor;

  static Color secondaryText(BuildContext context) =>
      isDark(context) ? AppColors.darkGrey : AppColors.grey600;

  static Color bodyText(BuildContext context) =>
      isDark(context) ? AppColors.white70 : AppColors.primaryTextColor;

  static Color border(BuildContext context) =>
      isDark(context)
          ? AppColors.grey.withValues(alpha: 0.32)
          : AppColors.grey200;

  static Color divider(BuildContext context) => border(context);

  static Color cardShadow(BuildContext context) =>
      isDark(context)
          ? AppColors.black.withValues(alpha: 0.45)
          : AppColors.black.withValues(alpha: 0.06);

  static Color headerOnGradient(BuildContext context) => AppColors.white;

  static Color headerButtonFill(BuildContext context) =>
      AppColors.white.withValues(alpha: isDark(context) ? 0.14 : 0.2);

  static List<Color> heroGradient(BuildContext context) {
    if (isDark(context)) {
      return [AppColors.teal900, const Color(0xFF121212)];
    }
    return [AppColors.deepTeal, AppColors.white];
  }

  static Gradient brandGradientFor(BuildContext context) =>
      isDark(context) ? AppColors.brandGradientDark : AppColors.brandGradient;

  static Color inactiveIndicator(BuildContext context) =>
      isDark(context)
          ? AppColors.grey.withValues(alpha: 0.45)
          : AppColors.grey.withValues(alpha: 0.3);
}
