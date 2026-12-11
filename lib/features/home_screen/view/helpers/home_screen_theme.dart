import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../styles/themes/app_button_theme.dart';
import '../../../../styles/themes/app_colors.dart';

/// Theme-aware colors for home screen views (light + dark).
class HomeScreenTheme {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static SystemUiOverlayStyle systemUiOverlay(BuildContext context) {
    final dark = isDark(context);
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
    );
  }

  static Gradient fullPageGradient(BuildContext context) =>
      AppColors.fullPageGradient(
        isDark(context) ? Brightness.dark : Brightness.light,
      );

  static Color appBarSolidFill(BuildContext context) =>
      AppColors.appBarSolidFill(
        isDark(context) ? Brightness.dark : Brightness.light,
      );

  static Color appBarChromeForeground(BuildContext context) =>
      isDark(context) ? AppColors.white : AppColors.deepIndigo;

  /// Visible outline for home cards in light theme only.
  static BorderSide lightThemeCardBorder(BuildContext context) {
    if (isDark(context)) return BorderSide.none;
    return const BorderSide(color: AppColors.grey300, width: 1);
  }

  static Color primaryText(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;

  static Color secondaryText(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.68);

  static Color headingText(BuildContext context) =>
      isDark(context) ? AppColors.white : AppColors.headingColor;

  static Color bodyText(BuildContext context) =>
      isDark(context) ? AppColors.white70 : AppColors.black90;

  static Color mutedText(BuildContext context) =>
      isDark(context) ? AppColors.darkGrey : AppColors.grey600;

  static Color subtleText(BuildContext context) =>
      isDark(context) ? AppColors.grey : AppColors.grey400;

  /// Opaque shell/page fill — avoids previous route/tab bleeding through on nav.
  static Color pageBackground(BuildContext context) => contentCanvas(context);

  /// Home dashboard canvas (soft grey light / true black dark).
  static Color homeCanvas(BuildContext context) =>
      isDark(context) ? AppColors.black : const Color(0xFFE8EDF3);

  /// Opaque panels / bars on top of the gradient.
  static Color contentCanvas(BuildContext context) =>
      isDark(context) ? AppColors.black : AppColors.white;

  static Color routineDetailPageBackground(BuildContext context) =>
      Colors.transparent;

  /// Choose Routine full page — same flat black / white as [pageBackground].
  static Color routinePickerBackground(BuildContext context) =>
      pageBackground(context);

  static Color routinePickerSurface(BuildContext context) =>
      cardSurface(context);

  static Color cardSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF141414) : AppColors.white;

  static Color elevatedSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF1A1A1A) : AppColors.white;

  static Color statCardSurface(BuildContext context) =>
      isDark(context) ? AppColors.darkSurface : AppColors.white;

  static Color statCardBorder(BuildContext context) =>
      isDark(context)
          ? AppColors.teal700.withValues(alpha: 0.28)
          : AppColors.transparent;

  static Color accentSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF1A1A1A) : AppColors.grey100;

  static Color border(BuildContext context) =>
      isDark(context)
          ? AppColors.grey.withValues(alpha: 0.32)
          : AppColors.grey200;

  static Color divider(BuildContext context) => border(context);

  static Color cardShadow(BuildContext context) =>
      isDark(context)
          ? AppColors.black.withValues(alpha: 0.45)
          : AppColors.black.withValues(alpha: 0.06);

  static Color appBarBackground(BuildContext context) =>
      pageBackground(context);

  static Color appBarForeground(BuildContext context) =>
      appBarChromeForeground(context);

  static Color appBarSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF1E1E1E) : AppColors.white;

  static Color appBarSurfaceForeground(BuildContext context) =>
      isDark(context) ? AppColors.teal400 : AppColors.teal800;

  static Color tabSelected(BuildContext context) =>
      isDark(context) ? AppColors.teal400 : AppColors.primaryColor;

  static Color tabUnselected(BuildContext context) => mutedText(context);

  static Color detailPrimary(BuildContext context) =>
      AppButtonTheme.actionFill(
        isDark(context) ? Brightness.dark : Brightness.light,
      );

  /// Matches [pageBackground] / [CustomAppBar] (home + steps shell).
  static Color meditationPageBackground(BuildContext context) =>
      pageBackground(context);

  static Color breathingPageBackground(BuildContext context) =>
      isDark(context) ? const Color(0xFF0D1A1A) : AppColors.teal50;

  static Color breathingSoftPageBackground(BuildContext context) =>
      isDark(context) ? const Color(0xFF0D1A24) : AppColors.teal50;

  static Color immersiveBreathingBackground(BuildContext context) =>
      isDark(context) ? const Color(0xFF0D0D1A) : const Color(0xFF1A1035);

  static Color immersiveBreathingText(BuildContext context) => AppColors.white;

  static Color immersiveBreathingSubtext(BuildContext context) =>
      AppColors.white70;

  static Color overlayLocked(BuildContext context) =>
      isDark(context) ? AppColors.black60 : AppColors.black.withValues(alpha: 0.54);

  static Color shimmerBase(BuildContext context) =>
      isDark(context)
          ? AppColors.grey.withValues(alpha: 0.35)
          : AppColors.grey;

  static Color shimmerHighlight(BuildContext context) =>
      isDark(context)
          ? AppColors.grey600.withValues(alpha: 0.5)
          : AppColors.white.withValues(alpha: 0.7);

  static Color bottomFadeColor(BuildContext context) => contentCanvas(context);

  static Gradient brandGradient(BuildContext context) =>
      AppColors.brandGradientFor(
        isDark(context) ? Brightness.dark : Brightness.light,
      );

  static Color statsCardGradientStart(BuildContext context) =>
      isDark(context)
          ? AppColors.teal800.withValues(alpha: 0.35)
          : AppColors.teal600.withValues(alpha: 0.08);

  static Color statsCardGradientEnd(BuildContext context) =>
      isDark(context)
          ? const Color(0xFF1A1A1A).withValues(alpha: 0.9)
          : AppColors.teal400.withValues(alpha: 0.03);

  static Color statsCardBorder(BuildContext context) =>
      isDark(context)
          ? AppColors.teal700.withValues(alpha: 0.35)
          : AppColors.teal600.withValues(alpha: 0.15);

  static List<Color> greetingGradient(BuildContext context) {
    if (isDark(context)) {
      return const [
        Color(0xFF0D3D3A),
        Color(0xFF0A2E2C),
        Color(0xFF1A1A1A),
      ];
    }
    return [
      AppColors.teal700.withValues(alpha: 0.9),
      AppColors.teal600.withValues(alpha: 0.85),
      AppColors.deepTeal.withValues(alpha: 0.75),
    ];
  }

  static List<Color> heroBannerGradient(BuildContext context) {
    if (isDark(context)) {
      return [AppColors.teal800, AppColors.teal900];
    }
    return [AppColors.teal500, AppColors.darkTeal];
  }

  /// Top hero fade (matches subscription plan screen).
  static List<Color> heroPageGradient(BuildContext context) {
    if (isDark(context)) {
      return [AppColors.teal900, const Color(0xFF121212)];
    }
    return [AppColors.deepTeal, AppColors.white];
  }

  static Color headerOnGradient(BuildContext context) => AppColors.white;

  static Color headerButtonFill(BuildContext context) =>
      AppColors.white.withValues(alpha: isDark(context) ? 0.14 : 0.2);

  static List<Color> bottomFadeGradient(BuildContext context) {
    final base = bottomFadeColor(context);
    return [base.withValues(alpha: 0), base];
  }
}
