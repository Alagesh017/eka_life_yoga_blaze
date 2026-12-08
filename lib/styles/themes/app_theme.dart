import 'package:flutter/material.dart';
import 'app_button_theme.dart';
import 'app_colors.dart';
import 'app_fonts.dart';
import 'app_typography.dart';

class AppTheme {
  static ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    useMaterial3: false,
    primaryColor: AppColors.primaryColor,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.deepIndigo,
      brightness: Brightness.light,
      primary: AppColors.deepIndigo,
      secondary: AppColors.lavenderPurple,
      tertiary: AppColors.tealCyan,
      surface: AppColors.white,
      onSurface: AppColors.black90,
      onPrimary: AppColors.white,
      onSecondary: AppColors.white,
    ),
    scaffoldBackgroundColor: AppColors.white,
    drawerTheme: const DrawerThemeData(
      backgroundColor: AppColors.white,
    ),
    textTheme: applySymbolFallbacksToTextTheme(
      TextTheme(
        displayLarge: AppFonts.heading.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: AppColors.textColor,
        ),
        bodyLarge: AppFonts.bodyText.copyWith(
          fontSize: 16,
          color: AppColors.textColor,
        ),
      ),
    ),
    buttonTheme: const ButtonThemeData(
      buttonColor: AppColors.primaryButtonColor,
      textTheme: ButtonTextTheme.primary,
    ),
    elevatedButtonTheme: AppButtonTheme.elevatedTheme(Brightness.light),
    filledButtonTheme: AppButtonTheme.filledTheme(Brightness.light),
    outlinedButtonTheme: AppButtonTheme.outlinedTheme(Brightness.light),
    textButtonTheme: AppButtonTheme.textTheme(Brightness.light),
    floatingActionButtonTheme:
        AppButtonTheme.fabTheme(Brightness.light),
    bottomAppBarTheme: const BottomAppBarTheme(
      color: Colors.transparent,
      elevation: 0,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.fixed,
      backgroundColor: AppColors.deepIndigo,
      contentTextStyle: AppFonts.bodyText.copyWith(color: AppColors.white),
    ),
  );

  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: false,
    primaryColor: AppColors.primaryColor,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.deepIndigo,
      brightness: Brightness.dark,
      primary: AppColors.white,
      secondary: AppColors.tealCyan,
      tertiary: AppColors.softLavender,
      surface: AppColors.darkScaffold,
      onSurface: AppColors.white,
      onPrimary: AppColors.deepIndigo,
    ),
    scaffoldBackgroundColor: AppColors.darkScaffold,
    drawerTheme: const DrawerThemeData(
      backgroundColor: AppColors.black,
    ),
    textTheme: applySymbolFallbacksToTextTheme(
      TextTheme(
        displayLarge: AppFonts.heading.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: AppColors.white,
        ),
        bodyLarge: AppFonts.bodyText.copyWith(
          fontSize: 16,
          color: AppColors.white70,
        ),
      ),
    ),
    iconTheme: const IconThemeData(color: AppColors.white70),
    dividerColor: AppColors.grey600,
    buttonTheme: const ButtonThemeData(
      buttonColor: AppColors.lavenderPurple,
      textTheme: ButtonTextTheme.primary,
    ),
    elevatedButtonTheme: AppButtonTheme.elevatedTheme(Brightness.dark),
    filledButtonTheme: AppButtonTheme.filledTheme(Brightness.dark),
    outlinedButtonTheme: AppButtonTheme.outlinedTheme(Brightness.dark),
    textButtonTheme: AppButtonTheme.textTheme(Brightness.dark),
    floatingActionButtonTheme:
        AppButtonTheme.fabTheme(Brightness.dark),
    bottomAppBarTheme: const BottomAppBarTheme(
      color: Colors.transparent,
      elevation: 0,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.fixed,
      backgroundColor: const Color(0xFF2A2A2A),
      contentTextStyle: AppFonts.bodyText.copyWith(color: AppColors.white),
    ),
  );
}
