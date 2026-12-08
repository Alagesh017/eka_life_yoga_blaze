import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppFonts {
  // Define the fonts
  static const String primaryFont = 'Poppins';
  static const String secondaryFont = 'Poppins';
  static const FontWeight fontWeightRegular = FontWeight.w400;
  static const FontWeight fontWeightSemibold = FontWeight.w600;
  static const FontWeight fontWeightBold = FontWeight.w700;
  static const FontWeight fontWeightExtraBold = FontWeight.w800;
  static const FontWeight fontWeightThin = FontWeight.w200;

  // Heading text style
  static const TextStyle heading = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: AppColors.black,
  );

  // Subheading text style
  static const TextStyle subheading = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.black60,
  );

  // Body text style
  static const TextStyle bodyText = TextStyle(
    fontSize: 16,
    color: AppColors.black90,
  );

  // Primary button text style with dynamic font size for better scaling
  static TextStyle primaryButtonTextStyle({double fontSize = 16}) {
    return TextStyle(
      fontFamily: primaryFont,
      fontSize: fontSize,
      fontWeight: FontWeight.bold,
      color: AppColors.white,
    );
  }

  // Secondary button text style
  static TextStyle secondaryButtonTextStyle({double fontSize = 16}) {
    return TextStyle(
      fontFamily: secondaryFont,
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      color: AppColors.black90,
    );
  }

  // Custom text style with a more flexible approach
  static TextStyle customTextStyle({
    double fontSize = 16,
    Color color = AppColors.black,
    FontWeight fontWeight = FontWeight.normal,
    String fontFamily = primaryFont,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );
  }
}
