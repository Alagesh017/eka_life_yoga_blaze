import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Profile onboarding steps — follows system / saved theme (light / dark).
class ProfileFlowTheme {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color pageBackground(BuildContext context) =>
      isDark(context) ? AppColors.black : AppColors.scaffoldLight;

  static Color headingText(BuildContext context) =>
      isDark(context) ? AppColors.textOnDark : AppColors.textOnLight;

  static Color bodyText(BuildContext context) =>
      isDark(context) ? AppColors.textOnDarkMuted : AppColors.textBody;

  static Color mutedText(BuildContext context) =>
      isDark(context) ? AppColors.textOnDarkMuted : AppColors.textBody;

  static Color subtleText(BuildContext context) => isDark(context)
      ? AppColors.textOnDarkMuted.withValues(alpha: 0.75)
      : AppColors.textBody.withValues(alpha: 0.75);

  static Color cardSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF141414) : AppColors.white;

  static Color accentSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF1C1C1C) : AppColors.cremeWhite;

  static Color border(BuildContext context) => isDark(context)
      ? AppColors.white.withValues(alpha: 0.14)
      : AppColors.black.withValues(alpha: 0.12);

  static Color cardShadow(BuildContext context) => isDark(context)
      ? AppColors.black.withValues(alpha: 0.6)
      : AppColors.black.withValues(alpha: 0.08);

  static Color selectedSegmentFill(BuildContext context) =>
      isDark(context) ? AppColors.white : AppColors.black;

  static Color selectedSegmentForeground(BuildContext context) =>
      isDark(context) ? AppColors.black : AppColors.white;

  static Color unselectedSegmentForeground(BuildContext context) => isDark(context)
      ? AppColors.white.withValues(alpha: 0.55)
      : AppColors.black.withValues(alpha: 0.45);

  static List<Color> heroBannerGradient(BuildContext context) =>
      isDark(context)
          ? const [AppColors.black, Color(0xFF111111)]
          : const [AppColors.scaffoldLight, AppColors.white];
}