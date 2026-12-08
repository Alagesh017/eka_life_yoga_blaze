import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_button_theme.dart';
import 'app_colors.dart';
import 'no_page_transitions.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.white : AppColors.textColor;
    final textBody = isDark ? AppColors.white70 : AppColors.bodyTextColor;

    return ThemeData(
      brightness: brightness,
      useMaterial3: true,
      primaryColor: AppColors.primaryColor,
      scaffoldBackgroundColor:
          isDark ? AppColors.darkScaffold : AppColors.backgroundColor,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.deepIndigo,
        brightness: brightness,
        primary: isDark ? AppColors.tealCyan : AppColors.deepIndigo,
        secondary: AppColors.lavenderPurple,
        tertiary: AppColors.tealCyan,
        surface: isDark ? AppColors.darkSurface : AppColors.white,
        onSurface: textPrimary,
        error: AppColors.errorColor,
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: isDark ? AppColors.black : AppColors.white,
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: AppColors.appBarSolidFill(brightness),
        foregroundColor: AppColors.appBarForeground(brightness),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.appBarForeground(brightness),
        ),
      ),
      textTheme: TextTheme(
        headlineMedium: GoogleFonts.poppins(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        bodyLarge: GoogleFonts.poppins(fontSize: 16, color: textBody),
        bodyMedium: GoogleFonts.poppins(fontSize: 14, color: textBody),
        labelLarge: GoogleFonts.poppins(
          fontWeight: FontWeight.w700,
          fontSize: 16,
          color: AppColors.white,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: AppButtonTheme.primaryStyle(brightness),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: AppButtonTheme.outlinedStyle(brightness),
      ),
      textButtonTheme: TextButtonThemeData(
        style: AppButtonTheme.textStyle(brightness),
      ),
      dividerColor: isDark ? AppColors.grey : AppColors.grey200,
      pageTransitionsTheme: kNoPageTransitionsTheme,
    );
  }
}