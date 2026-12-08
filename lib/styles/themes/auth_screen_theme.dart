import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_button_theme.dart';
import 'app_colors.dart';

/// Shared light/dark styling for login, welcome, and registration flows.
class AuthScreenTheme {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static ColorScheme _cs(BuildContext context) =>
      Theme.of(context).colorScheme;

  /// Login, welcome, forgot password — shared hero gradient.
  static List<Color> authHeroGradient(BuildContext context) {
    if (isDark(context)) {
      return const [
        Color(0xFF000000),
        Color(0xFF0A0A0A),
        Color(0xFF141414),
      ];
    }
    return const [AppColors.lavenderPurple, AppColors.deepIndigo];
  }

  static List<Color> welcomePageGradient(BuildContext context) =>
      authHeroGradient(context);

  static List<Color> loginPageGradient(BuildContext context) =>
      authHeroGradient(context);

  static List<Color> registrationPageGradient(BuildContext context) {
    if (isDark(context)) {
      return const [
        Color(0xFF000000),
        Color(0xFF0A0A0A),
        Color(0xFF121212),
      ];
    }
    return const [
      AppColors.deepIndigo,
      Color(0xFF2A2480),
      Color(0xFF5A3FD4),
    ];
  }

  static Color pageOverlay(BuildContext context) => isDark(context)
      ? AppColors.black.withValues(alpha: 0.55)
      : AppColors.deepTeal.withValues(alpha: 0.28);

  static Color authCardSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF1A1A1A) : AppColors.white;

  static Color glassBaseColor(BuildContext context) => authCardSurface(context);

  static double glassBaseOpacity(BuildContext context) =>
      isDark(context) ? 1.0 : 0.98;

  static double glassBorderOpacity(BuildContext context) =>
      isDark(context) ? 0.45 : 0.3;

  static Color titleOnCard(BuildContext context) => _cs(context).onSurface;

  static Color subtitleOnCard(BuildContext context) =>
      _cs(context).onSurfaceVariant;

  static Color dividerLine(BuildContext context) => isDark(context)
      ? _cs(context).outlineVariant
      : AppColors.grey400;

  static Color dividerLabel(BuildContext context) =>
      subtitleOnCard(context);

  static Color fieldText(BuildContext context) => _cs(context).onSurface;

  static Color textOnHeroBackground(BuildContext context) =>
      isDark(context) ? AppColors.white : AppColors.white;

  static Color mutedOnHeroBackground(BuildContext context) =>
      isDark(context) ? AppColors.white70 : AppColors.white.withValues(alpha: 0.85);

  static Color linkAccent(BuildContext context) =>
      isDark(context) ? AppColors.teal200 : AppColors.teal700;

  static Color iconOnField(BuildContext context) =>
      _cs(context).onSurfaceVariant;

  static TextStyle cardTitle(BuildContext context) => GoogleFonts.poppins(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: titleOnCard(context),
      );

  static TextStyle cardSubtitle(BuildContext context) => GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: subtitleOnCard(context),
      );

  static TextStyle footerOnBackground(BuildContext context) =>
      GoogleFonts.poppins(
        fontSize: 14,
        color: mutedOnHeroBackground(context),
      );

  static InputDecoration inputDecoration(
    BuildContext context, {
    required String hint,
    String? label,
    IconData? prefixIcon,
    Widget? suffix,
  }) {
    final cs = _cs(context);
    return InputDecoration(
      filled: true,
      fillColor:
          isDark(context) ? cs.surfaceContainerHighest : AppColors.white,
      labelText: label,
      labelStyle: TextStyle(
        color: cs.onSurfaceVariant,
        fontWeight: FontWeight.w500,
      ),
      hintText: hint,
      hintStyle: TextStyle(color: cs.onSurfaceVariant.withValues(alpha: 0.85)),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: iconOnField(context), size: 22)
          : null,
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(
          color: isDark(context) ? cs.outlineVariant : AppColors.grey300,
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(
          color: isDark(context) ? cs.primary : AppColors.grey600,
          width: 2,
        ),
      ),
      suffixIcon: suffix,
    );
  }

  static Color registrationCardColor(BuildContext context) =>
      authCardSurface(context);

  static Color primaryButtonBackground(BuildContext context) =>
      AppButtonTheme.actionFill(
        isDark(context) ? Brightness.dark : Brightness.light,
      );

  static Color primaryButtonForeground(BuildContext context) =>
      AppColors.white;

  static Color stepActive(BuildContext context) => isDark(context)
      ? AppColors.white
      : AppColors.teal700;

  static Color stepInactive(BuildContext context) => isDark(context)
      ? const Color(0xFF3A3A3A)
      : AppColors.grey300;

  static Color stepLabelActive(BuildContext context) => titleOnCard(context);

  static Color stepLabelInactive(BuildContext context) =>
      subtitleOnCard(context);

  static Color outlinedOnCardBorder(BuildContext context) => isDark(context)
      ? AppColors.white.withValues(alpha: 0.5)
      : AppColors.primaryColor;

  static Color outlinedOnCardForeground(BuildContext context) =>
      titleOnCard(context);

  static Color linkOnCard(BuildContext context) => isDark(context)
      ? AppColors.teal200
      : AppColors.teal700;

  static Color registrationLogoBadge(BuildContext context) => isDark(context)
      ? _cs(context).surfaceContainerHigh
      : AppColors.teal50;

  static List<Color> registrationTitleGradient(BuildContext context) {
    if (isDark(context)) {
      return const [AppColors.teal200, AppColors.teal50];
    }
    return const [AppColors.teal700, AppColors.teal900];
  }

  static Color registrationFieldFill(BuildContext context) => isDark(context)
      ? _cs(context).surfaceContainerHighest
      : AppColors.teal900.withValues(alpha: 0.04);

  static Color registrationFieldBorder(BuildContext context) => isDark(context)
      ? _cs(context).outlineVariant
      : AppColors.grey300;

  static Color registrationFieldFocus(BuildContext context) => isDark(context)
      ? _cs(context).primary
      : AppColors.teal900;

  static Color registrationIcon(BuildContext context) => isDark(context)
      ? _cs(context).primary
      : AppColors.teal900;

  static Color socialGoogleBackground(BuildContext context) => isDark(context)
      ? _cs(context).surfaceContainerHigh
      : AppColors.white;

  static Color socialGoogleBorder(BuildContext context) =>
      _cs(context).outlineVariant;

  static Color socialGoogleLoading(BuildContext context) =>
      _cs(context).onSurface;
}
