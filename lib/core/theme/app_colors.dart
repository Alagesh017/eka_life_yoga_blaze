import 'package:flutter/material.dart';

/// Eka Life Yoga — colors from brand icon & logo (navy · purple · cyan).
class AppColors {
  AppColors._();

  // ── Brand core ───────────────────────────────────────────────────────────
  /// App icon background / dark splash (`#0F1B4C`).
  static const Color deepIndigo = Color(0xFF0F1B4C);

  /// Lotus petal violet accent (`#7B4DFF`).
  static const Color lavenderPurple = Color(0xFF7B4DFF);

  /// Chakra glow / primary accent (`#00C9E0`).
  static const Color tealCyan = Color(0xFF00C9E0);

  /// Light splash & soft surfaces (`#E8E4F3`).
  static const Color softLavender = Color(0xFFE8E4F3);

  static const Color brandNavy = Color(0xFF000033);
  static const Color electricBlue = Color(0xFF00EAFF);

  static const Gradient brandGradient = LinearGradient(
    colors: [deepIndigo, lavenderPurple, tealCyan],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Onboarding / primary CTA (replaces reference orange).
  static const Gradient onboardingCtaGradient = LinearGradient(
    colors: [lavenderPurple, tealCyan],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // ── Theme roles ──────────────────────────────────────────────────────────
  static const Color primaryColor = tealCyan;
  static const Color secondaryColor = lavenderPurple;
  static const Color scaffoldLight = Color(0xFFFFFFFF);
  static const Color scaffoldDark = Color(0xFF000000);
  static const Color surfaceDark = Color(0xFF141414);

  static const Color textOnDark = Color(0xFFFFFFFF);
  static const Color textOnDarkMuted = Color(0xB3FFFFFF);
  static const Color textOnLight = deepIndigo;
  static const Color textBody = Color(0xFF5C6B8A);

  // ── Native splash (flutter_native_splash) ────────────────────────────────
  static const Color splashBackgroundLight = softLavender;
  static const Color splashBackgroundDark = deepIndigo;

  // ── Onboarding overlay ───────────────────────────────────────────────────
  static const Color onboardingScrim = Color(0x99000000);
  static const Color onboardingIndicatorActive = textOnDark;
  static const Color onboardingIndicatorInactive = Color(0x66FFFFFF);

  // ── Controls ─────────────────────────────────────────────────────────────
  static const Color disabledFill = Color(0xFFCDCDD0);
  static const Color disabledOnFill = Color(0xFF84919D);
  static const Color borderLight = Color(0xFFDDD8EA);

  // ── Feedback ─────────────────────────────────────────────────────────────
  static const Color error = Color(0xFFC80000);
  static const Color success = Color(0xFF1A845A);
  static const Color warning = Color(0xFFFFA500);

  // ── Primitives ───────────────────────────────────────────────────────────
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color transparent = Color(0x00000000);

  // ── Legacy aliases (widgets still reference these) ───────────────────────
  static const Color primaryButtonColor = deepIndigo;
  static const Color primaryButtonTextColor = white;
  static const Color backgroundColor = scaffoldLight;
  static const Color textColor = textOnLight;
  static const Color bodyTextColor = textBody;
  static const Color grey200 = borderLight;
  static const Color grey = Color(0xFF616161);
  static const Color disabledButtonColor = disabledFill;
  static const Color disabledButtonTextColor = disabledOnFill;
  static const Color errorColor = error;
  static const Color successColor = success;
  static const Color warningColor = warning;
  static const Color black90 = Color(0xE6000000);
  static const Color white70 = textOnDarkMuted;
  static const Color darkScaffold = scaffoldDark;
  static const Color darkSurface = surfaceDark;

  // ── Educer port aliases (profile flow) ─────────────────────────────────────
  static const Color deepTeal = deepIndigo;
  static const Color darkTeal = deepIndigo;
  static const Color teal500 = tealCyan;
  static const Color teal700 = Color(0xFF0097A7);
  static const Color teal800 = deepIndigo;
  static const Color teal900 = brandNavy;
  static const Color teal50 = softLavender;
  static const Color headingColor = textOnLight;
  static const Color grey300 = borderLight;
  static const Color grey400 = Color(0xFF9E9E9E);
  static const Color grey600 = grey;
  static const Color darkGrey = Color(0xFF424242);
  static const Color red600 = error;
  static const Color orange = warning;
  static const Color black60 = Color(0x99000000);
  static const Color green = success;
  static const Color yellow = Color(0xFFFFEB3B);
  static const Color red = error;
  static const Color redAccent = error;
  static const Color teal300 = Color(0xFF4DD0E1);
  static const Color teal400 = tealCyan;
  static const Color teal600 = Color(0xFF00838F);
  static const Color tealMid = tealCyan;
  static const Color tealEnd = deepIndigo;
  static const Color cremeWhite = softLavender;
  static const Color blue = electricBlue;
  static const Color purple = lavenderPurple;
  static const Color pink = Color(0xFFE91E8C);

  static Gradient brandGradientFor(Brightness brightness) => brandGradient;

  static Color appBarSolidFill(Brightness brightness) =>
      brightness == Brightness.dark ? black : white;

  static Color appBarForeground(Brightness brightness) =>
      brightness == Brightness.dark ? white : deepIndigo;

  static LinearGradient fullPageGradient(Brightness brightness) {
    final fill = brightness == Brightness.dark ? black : white;
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [fill, fill, fill, fill],
    );
  }
}