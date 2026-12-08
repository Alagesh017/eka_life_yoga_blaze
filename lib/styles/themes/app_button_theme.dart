import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Shared Material button styles for Eka Life Yoga (light + dark).
class AppButtonTheme {
  AppButtonTheme._();

  static Color actionFill(Brightness brightness) =>
      brightness == Brightness.dark
          ? AppColors.lavenderPurple
          : AppColors.deepIndigo;

  static Color actionOnFill(Brightness brightness) => AppColors.white;

  static Color actionTonalFill(Brightness brightness) =>
      brightness == Brightness.dark
          ? AppColors.lavenderPurple.withValues(alpha: 0.22)
          : AppColors.softLavender;

  static Color actionTonalOnFill(Brightness brightness) =>
      brightness == Brightness.dark ? AppColors.white : AppColors.deepIndigo;

  static ButtonStyle primaryActionStyle(Brightness brightness) {
    return ElevatedButton.styleFrom(
      backgroundColor: actionFill(brightness),
      foregroundColor: actionOnFill(brightness),
      disabledBackgroundColor: AppColors.disabledButtonColor,
      disabledForegroundColor: AppColors.disabledButtonTextColor,
      elevation: 0,
      shadowColor: AppColors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: GoogleFonts.poppins(
        fontWeight: FontWeight.w700,
        fontSize: 16,
        color: AppColors.white,
      ),
    );
  }

  static ButtonStyle filledActionStyle(Brightness brightness) {
    return FilledButton.styleFrom(
      backgroundColor: actionFill(brightness),
      foregroundColor: actionOnFill(brightness),
      disabledBackgroundColor: AppColors.disabledButtonColor,
      disabledForegroundColor: AppColors.disabledButtonTextColor,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: GoogleFonts.poppins(
        fontWeight: FontWeight.w700,
        fontSize: 15,
        color: AppColors.white,
      ),
    );
  }

  static ButtonStyle tonalActionStyle(Brightness brightness) {
    return FilledButton.styleFrom(
      backgroundColor: actionTonalFill(brightness),
      foregroundColor: actionTonalOnFill(brightness),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: GoogleFonts.poppins(
        fontWeight: FontWeight.w600,
        fontSize: 15,
      ),
    );
  }

  static ElevatedButtonThemeData elevatedTheme(Brightness brightness) {
    return ElevatedButtonThemeData(style: primaryActionStyle(brightness));
  }

  static FilledButtonThemeData filledTheme(Brightness brightness) {
    return FilledButtonThemeData(style: filledActionStyle(brightness));
  }

  static OutlinedButtonThemeData outlinedTheme(Brightness brightness) {
    final fg =
        brightness == Brightness.dark ? AppColors.white : AppColors.deepIndigo;
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: fg,
        side: BorderSide(
          color: brightness == Brightness.dark
              ? AppColors.white.withValues(alpha: 0.35)
              : AppColors.deepIndigo.withValues(alpha: 0.45),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
      ),
    );
  }

  static TextButtonThemeData textTheme(Brightness brightness) {
    return TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: brightness == Brightness.dark
            ? AppColors.white
            : AppColors.black90,
        textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
      ),
    );
  }

  static FloatingActionButtonThemeData fabTheme(Brightness brightness) {
    return FloatingActionButtonThemeData(
      backgroundColor: actionFill(brightness),
      foregroundColor: AppColors.white,
      elevation: 4,
    );
  }

  /// Standard height for sheet/dialog Cancel + Apply rows (matches primary CTAs).
  static const double sheetActionHeight = 48;
  static const BorderRadius sheetActionRadius =
      BorderRadius.all(Radius.circular(14));

  static ButtonStyle sheetCancelStyle(Brightness brightness) {
    final fg = actionTonalOnFill(brightness);
    return OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(sheetActionHeight),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      foregroundColor: fg,
      side: BorderSide(
        color: brightness == Brightness.dark
            ? AppColors.white.withValues(alpha: 0.35)
            : AppColors.deepIndigo.withValues(alpha: 0.45),
        width: 1.5,
      ),
      shape: const RoundedRectangleBorder(borderRadius: sheetActionRadius),
      textStyle: GoogleFonts.poppins(
        fontWeight: FontWeight.w600,
        fontSize: 16,
        color: fg,
      ),
    );
  }

  static ButtonStyle sheetPrimaryStyle(Brightness brightness) {
    return ElevatedButton.styleFrom(
      minimumSize: const Size.fromHeight(sheetActionHeight),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      backgroundColor: actionFill(brightness),
      foregroundColor: actionOnFill(brightness),
      elevation: 0,
      shadowColor: AppColors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: sheetActionRadius),
      textStyle: GoogleFonts.poppins(
        fontWeight: FontWeight.w700,
        fontSize: 16,
        color: AppColors.white,
      ),
    );
  }

  static ButtonStyle sheetPrimaryFilledStyle(Brightness brightness) {
    return FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(sheetActionHeight),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      backgroundColor: actionFill(brightness),
      foregroundColor: actionOnFill(brightness),
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: sheetActionRadius),
      textStyle: GoogleFonts.poppins(
        fontWeight: FontWeight.w700,
        fontSize: 16,
        color: AppColors.white,
      ),
    );
  }

  /// Cancel / primary pair used in bottom sheets (equal width, same height).
  static Widget sheetDualActions({
    required BuildContext context,
    required VoidCallback onCancel,
    required VoidCallback onConfirm,
    String cancelLabel = 'Cancel',
    String confirmLabel = 'Apply',
    bool useFilledConfirm = false,
  }) {
    final brightness = Theme.of(context).brightness;
    final confirmStyle = useFilledConfirm
        ? sheetPrimaryFilledStyle(brightness)
        : sheetPrimaryStyle(brightness);
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: onCancel,
            style: sheetCancelStyle(brightness),
            child: Text(cancelLabel),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: useFilledConfirm
              ? FilledButton(
                  onPressed: onConfirm,
                  style: confirmStyle,
                  child: Text(confirmLabel),
                )
              : ElevatedButton(
                  onPressed: onConfirm,
                  style: confirmStyle,
                  child: Text(confirmLabel),
                ),
        ),
      ],
    );
  }

  static Widget sheetDualIconActions({
    required BuildContext context,
    required VoidCallback onSecondary,
    required VoidCallback onPrimary,
    required String secondaryLabel,
    required String primaryLabel,
    IconData secondaryIcon = Icons.clear_rounded,
    IconData primaryIcon = Icons.check_rounded,
  }) {
    final brightness = Theme.of(context).brightness;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onSecondary,
            style: sheetCancelStyle(brightness),
            icon: Icon(secondaryIcon, size: 20),
            label: Text(secondaryLabel),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: onPrimary,
            style: sheetPrimaryStyle(brightness),
            icon: Icon(primaryIcon, size: 20, color: AppColors.white),
            label: Text(primaryLabel),
          ),
        ),
      ],
    );
  }
}
