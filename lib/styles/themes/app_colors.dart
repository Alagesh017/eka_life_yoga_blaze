import 'package:flutter/material.dart';

/// Eka Life Yoga brand palette:
/// Deep Indigo · Lavender Purple · Teal Cyan · Soft Lavender
class AppColors {
  // =========================
  // Brand core (Eka Life Yoga)
  // =========================
  static const Color deepIndigo = Color(0xFF0F1B4C);
  static const Color lavenderPurple = Color(0xFF7B4DFF);
  static const Color tealCyan = Color(0xFF00C9E0);
  static const Color softLavender = Color(0xFFE8E4F3);

  // =========================
  // Brand gradient (Indigo → Purple → Cyan)
  // =========================
  static const Color tealStart = deepIndigo;
  static const Color tealMid = Color(0xFF5A3FD4);
  static const Color tealEnd = tealCyan;

  static const Gradient brandGradient = LinearGradient(
    colors: [deepIndigo, lavenderPurple, tealCyan],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient brandGradientDark = LinearGradient(
    colors: [
      Color(0xFF070D28),
      Color(0xFF121A45),
      Color(0xFF0A1628),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static Gradient brandGradientFor(Brightness brightness) {
    return brightness == Brightness.dark ? brandGradientDark : brandGradient;
  }

  static const Gradient brandGradientRTOL = LinearGradient(
    colors: [deepIndigo, Color(0xFF5A3FD4), tealCyan],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static Gradient brandGradientRTOLFor(Brightness brightness) {
    return brightness == Brightness.dark
        ? const LinearGradient(
            colors: [
              Color(0xFF070D28),
              Color(0xFF2D2480),
              Color(0xFF0A1628),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          )
        : brandGradientRTOL;
  }

  static const Gradient ctaBorderGradient = LinearGradient(
    colors: [tealCyan, lavenderPurple, tealEnd, Color(0xFF4DD0E8)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // =========================
  // Theme: brand palette (grouped)
  // =========================
  static const Color darkTeal = Color(0xFF1E2A6E);
  static const Color deepTeal = deepIndigo;
  static const Color lightTeal = Color(0xFF7EE7F5);
  static const Color logoColor = tealCyan;
  static const Color paleTeal = softLavender;
  static const Color primaryColor = tealCyan;
  static const Color secondaryColor = lavenderPurple;

  // =========================
  // Accent shades (mapped for legacy `teal*` usages)
  // =========================
  static const Color teal50 = softLavender;
  static const Color teal100 = Color(0xFFDED8F0);
  static const Color teal200 = Color(0xFFC4B8F5);
  static const Color teal300 = Color(0xFF9B8AFF);
  static const Color teal400 = Color(0xFF5CE4F4);
  static const Color teal500 = Color(0xFF33D6EA);
  static const Color teal600 = Color(0xFF00B8D4);
  static const Color teal700 = Color(0xFF4A35C9);
  static const Color teal800 = Color(0xFF2A2278);
  static const Color teal900 = deepIndigo;

  // =========================
  // App Colors (Alphabetical)
  // =========================
  static const Color authPrimaryButtonColor = deepIndigo;
  static const Color amberAccent = Color(0xFFFFAB00);
  static const Color backgroundColor = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color black3C4048 = Color(0xFF3C4048);
  static const Color black12 = Color(0x1F000000);
  static const Color black60 = Color(0x99000000);
  static const Color black90 = Color(0xE6000000);
  static const Color blue50 = Color(0xFFE8E4F8);
  static const Color blue = lavenderPurple;
  static const Color bluePrimary = Color(0xFFB8F0FA);
  static const Color blueShade1 = Color(0xFFE8F9FF);
  static const Color blueShade2 = Color(0xFFC4D9FF);
  static const Color bodyTextColor = Color(0xFF5C6B8A);
  static const Color borderColor = Color(0xFFC8C2DC);
  static const Color brandGoldColor = Color(0xFFE5AD18);
  static const Color brandPrimaryColor = deepIndigo;
  static const Color brandPurple = lavenderPurple;
  static const Color brandSecondaryColor = Color(0xFF9D4EDD);
  static const Color brandTeritaryColor = tealCyan;
  static const Color buyGoatColor = deepIndigo;
  static const Color checkboxBorderColor = lavenderPurple;
  static const Color chipLabel = Color(0xFFC8C8C8);
  static const Color circleBorder = Color(0xFF4A5A9A);
  static const Color commenceTimeColor = Color(0xFF95B5D8);
  static const Color cremeWhite = Color(0xFFFBFBFB);
  static const Color darkGrey = Color(0xFFB2B2B2);
  static const Color darkPrimaryButtonBgColor = tealCyan;
  static const Color darkerGrey = Color(0xFF999999);
  static const Color deepOrange = Color(0xFFFF5722);
  static const Color disabledButtonColor = Color.fromARGB(255, 205, 205, 208);
  static const Color disabledButtonTextColor =
      Color.fromARGB(255, 132, 145, 157);
  static const Color dividerColor = Color(0xFFD6DAE0);
  static const Color errorColor = Color(0xFFC80000);
  static const Color foregroundColor = deepIndigo;
  static const Color formErrorColor = Color(0xFFC80000);
  static const Color fullWhite = Color(0xFFFFFFFF);
  static const Color goldyellow = Color(0xFFffbf00);
  static const Color green50 = Color.fromARGB(255, 232, 245, 233);
  static const Color green = Color(0xFF1A845A);
  static const Color green300 = Color(0xFF66BB6A);
  static const Color green500 = Color(0xFF388E3C);
  static const Color green600 = Color(0xFF2E7D32);
  static const Color greenBright = Color(0xFF0A9C49);
  static const Color grey = Color(0xFF616161);
  static const Color grey100 = Color(0xFFF7F7F9);
  static const Color grey200 = Color(0xFFDDD8EA);
  static const Color grey300 = Color(0xFFC8C2DC);
  static const Color grey400 = Color(0xFFBDBDBD);
  static const Color grey600 = Color(0xFF7F7F7F);
  static const Color greyGold = Color(0xFF8A7B60);
  static const Color greyLight = Color(0xFF9E9E9E);
  static const Color greyBlue = Color(0xFF3C4A7B);
  static const Color halfgrey = Color(0xFFc8c8c8);
  static const Color headerColor = deepIndigo;
  static const Color headingColor = deepIndigo;
  static const Color inputBorderColor = Color(0xFFC4C4C4);
  static Color inputFieldBgColor =
      const Color(0xFFC4C4C4).withValues(alpha: 0.25);
  static const Color indigo = deepIndigo;
  static const Color inputfieldLabelColor = Color(0xFF999999);
  static const Color labelColor = Color(0xFF666666);
  static const Color lastChattedTimeColor = Color(0xFF95BFD8);
  static const Color lavendar = Color(0xFFC5BAFF);
  static const Color lavendarDark = Color(0xFF9B8AFF);
  static const Color lightBlueText = Color(0xFF6B8AB8);
  static const Color lightGrey = Color(0xFFd6dad5);
  static const Color lightGreyEAEAEA = Color(0xFFEAEAEA);
  static const Color lighterGrey = Color(0xFFe1e1e1);
  static const Color lightOrange = Color(0xFFFFE8D6);
  static const Color lightblue = Color(0xFFBFCDDE);
  static const Color limeGreen = Color(0xFF36d011);
  /// Pose landmark dots/lines on yoga camera (greenish-yellow, not flat yellow).
  static const Color poseOverlayLimeYellow = Color(0xFFC5E835);
  static const Color msgDisabledTextColor = deepIndigo;
  static const Color noPicksColor = Color(0xFF79A3BC);
  static const Color noResultIconColor = Color.fromRGBO(191, 205, 222, 0.25);
  static const Color orangeGold = Color(0xFFC99200);
  static const Color orange = Color(0xFFFFA500);
  static const Color orange50 = Color.fromARGB(255, 255, 243, 224);
  static const Color pink = Color(0xFFFFCEF3);
  static const Color pinkShade2 = Color(0xFFFDB7EA);
  static const Color primaryButtonColor = deepIndigo;
  static const Color primaryButtonTextColor = Color(0xFFFFFFFF);
  static const Color primaryTextColor = deepIndigo;
  static const Color purple = lavenderPurple;
  static const Color red50 = Color.fromARGB(255, 255, 235, 238);
  static const Color red = Color(0xFFF24E58);
  static const Color redAccent = Color(0xFFFF5252);
  static const Color red300 = Color(0xFFE57373);
  static const Color red600 = Color(0xFFD32F2F);
  static const Color removeSelectedColor = Color(0xFFED1C24);
  static const Color secondaryTextColor = Color(0xFF666666);
  static const Color selected = Color(0xFFDB4446);
  static const Color selectedColor = lavenderPurple;
  static const Color selectedTeamColor = deepIndigo;
  static Color shimmerBarBlackColor = Colors.black.withValues(alpha: 0.04);
  static Color shimmerBarWhiteColor = Colors.white.withValues(alpha: 0.04);
  static const Color shimmerGrey = Color(0xFFF1F4F6);
  static const Color sliderBorderGreen = Color(0xFF008A55);
  static const Color sliderGreen = Color(0xFF00D081);
  static const Color solidBgcolor = Color(0xFFFFFFFF);
  static const Color textColor = deepIndigo;
  static Color textFieldBgColor =
      const Color(0xFFC4C4C4).withValues(alpha: 0.25);
  static const Color textSecondaryColor = Color(0xFF5C6B8A);
  static const Color thirdTextColor = Color(0xFF6B8AB8);
  static const Color transparent = Color(0x00000000);
  static const Color white40 = Color(0x66FFFFFF);
  static const Color white70 = Color(0xB3FFFFFF);
  static const Color white = Color(0xFFFFFFFF);
  static const Color whiteFDFDFD = Color(0xFFFDFDFD);
  static const Color yellow = Color(0xFFFBF3B9);
  static const Color yellowBtnBg = Color(0xFFC99200);
  static const Color yellowBtnFg = deepIndigo;
  static const Color yellowShade2 = Color(0xFFFCF596);
  static const Color yellowTintButtonColor = Color(0xFFC99200);
  static const Color medalGold = Color(0xFFC99200);
  static const Color medalSilver = Color(0xFFC0C0C0);
  static const Color medalBronze = Color(0xFFCD7F32);

  /// Dark-mode scaffold / surfaces aligned with Deep Indigo brand.
  static const Color darkScaffold = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF141414);
  static const Color darkElevated = Color(0xFF1A1A1A);

  /// Solid app bar: black (dark) or white (light).
  static Color appBarSolidFill(Brightness brightness) =>
      brightness == Brightness.dark ? black : const Color(0xFFFFFFFF);

  /// Full screen behind content — top matches app bar, then brand through bottom.
  static LinearGradient fullPageGradient(Brightness brightness) {
    final fill = brightness == Brightness.dark ? black : const Color(0xFFFFFFFF);
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [fill, fill, fill, fill],
    );
  }
}
