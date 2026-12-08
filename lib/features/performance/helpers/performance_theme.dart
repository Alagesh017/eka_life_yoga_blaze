import 'package:flutter/material.dart';

import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../../styles/themes/app_colors.dart';

class PerformanceTheme {
  static Color pageBackground(BuildContext context) =>
      HomeScreenTheme.pageBackground(context);

  static Color cardSurface(BuildContext context) =>
      HomeScreenTheme.cardSurface(context);

  static Color headingText(BuildContext context) =>
      HomeScreenTheme.headingText(context);

  static Color bodyText(BuildContext context) =>
      HomeScreenTheme.bodyText(context);

  static Color mutedText(BuildContext context) =>
      HomeScreenTheme.mutedText(context);

  static Color border(BuildContext context) =>
      HomeScreenTheme.border(context);

  static Color selectedText(BuildContext context) =>
      HomeScreenTheme.isDark(context) ? AppColors.white : AppColors.black;

  static Color warningSurface(BuildContext context) =>
      HomeScreenTheme.isDark(context)
          ? const Color(0xFF2A1A12)
          : const Color(0xFFFFF4E5);

  static Color warningBorder(BuildContext context) =>
      HomeScreenTheme.isDark(context)
          ? AppColors.orange.withValues(alpha: 0.55)
          : AppColors.orange.withValues(alpha: 0.35);

  static Color warningText(BuildContext context) =>
      HomeScreenTheme.isDark(context)
          ? AppColors.orange
          : const Color(0xFF8A4B00);
}
