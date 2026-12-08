import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Login / welcome — follows saved light or dark theme.
class AuthScreenTheme {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static ColorScheme _cs(BuildContext context) =>
      Theme.of(context).colorScheme;

  static List<Color> authHeroGradient(BuildContext context) {
    if (isDark(context)) {
      return const [
        AppColors.black,
        Color(0xFF1A1A1A),
        Color(0xFF2A2A2A),
      ];
    }
    return const [
      AppColors.white,
      AppColors.scaffoldLight,
      Color(0xFFE8E8E8),
    ];
  }

  static Color pageOverlay(BuildContext context) => isDark(context)
      ? AppColors.black.withValues(alpha: 0.45)
      : AppColors.white.withValues(alpha: 0.35);

  static Color authCardSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF141414) : AppColors.white;

  static Color titleOnCard(BuildContext context) => _cs(context).onSurface;

  static Color subtitleOnCard(BuildContext context) =>
      _cs(context).onSurfaceVariant;

  static Color dividerLine(BuildContext context) => subtleBorder(context);

  static Color dividerLabel(BuildContext context) => subtitleOnCard(context);

  static Color fieldText(BuildContext context) => _cs(context).onSurface;

  static Color textOnHeroBackground(BuildContext context) =>
      isDark(context) ? AppColors.white : AppColors.black;

  static Color linkOnCard(BuildContext context) =>
      isDark(context) ? AppColors.white : AppColors.black;

  static Color outlinedOnCardBorder(BuildContext context) => isDark(context)
      ? AppColors.white.withValues(alpha: 0.45)
      : AppColors.black.withValues(alpha: 0.35);

  static Color outlinedOnCardForeground(BuildContext context) =>
      titleOnCard(context);

  static TextStyle cardTitle(BuildContext context) => GoogleFonts.poppins(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: titleOnCard(context),
      );

  static Color primaryButtonBackground(BuildContext context) =>
      isDark(context) ? AppColors.white : AppColors.black;

  static Color primaryButtonForeground(BuildContext context) =>
      isDark(context) ? AppColors.black : AppColors.white;

  static Color subtleBorder(BuildContext context) => isDark(context)
      ? AppColors.white.withValues(alpha: 0.14)
      : AppColors.black.withValues(alpha: 0.12);

  static InputDecoration inputDecoration(
    BuildContext context, {
    required String hint,
    Widget? suffix,
  }) {
    final cs = _cs(context);
    return InputDecoration(
      filled: true,
      fillColor: isDark(context)
          ? cs.surfaceContainerHighest
          : AppColors.cremeWhite,
      hintText: hint,
      hintStyle: TextStyle(color: cs.onSurfaceVariant.withValues(alpha: 0.85)),
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(
          color: isDark(context) ? cs.outlineVariant : AppColors.borderLight,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(
          color: isDark(context) ? AppColors.white : AppColors.black,
          width: 2,
        ),
      ),
      suffixIcon: suffix,
    );
  }
}