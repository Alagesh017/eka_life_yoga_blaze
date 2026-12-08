import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppButtonTheme {
  AppButtonTheme._();

  static Color actionFill(Brightness brightness) =>
      brightness == Brightness.dark
          ? AppColors.lavenderPurple
          : AppColors.deepIndigo;

  static ButtonStyle primaryStyle(Brightness brightness) {
    return ElevatedButton.styleFrom(
      backgroundColor: actionFill(brightness),
      foregroundColor: AppColors.white,
      disabledBackgroundColor: AppColors.disabledButtonColor,
      disabledForegroundColor: AppColors.disabledButtonTextColor,
      elevation: 0,
      shadowColor: AppColors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: GoogleFonts.poppins(
        fontWeight: FontWeight.w700,
        fontSize: 16,
      ),
    );
  }

  static ButtonStyle outlinedStyle(Brightness brightness) {
    final border = brightness == Brightness.dark
        ? AppColors.tealCyan
        : AppColors.deepIndigo;
    final fg =
        brightness == Brightness.dark ? AppColors.white : AppColors.deepIndigo;
    return OutlinedButton.styleFrom(
      foregroundColor: fg,
      disabledForegroundColor: AppColors.disabledButtonTextColor,
      side: BorderSide(color: border, width: 1.5),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: GoogleFonts.poppins(
        fontWeight: FontWeight.w600,
        fontSize: 15,
      ),
    );
  }

  static ButtonStyle textStyle(Brightness brightness) {
    final fg =
        brightness == Brightness.dark ? AppColors.tealCyan : AppColors.deepIndigo;
    return TextButton.styleFrom(
      foregroundColor: fg,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      textStyle: GoogleFonts.poppins(
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    );
  }
}