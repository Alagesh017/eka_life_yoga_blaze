import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// System fonts that cover arrows, math symbols, and emoji when Poppins cannot.
const List<String> kSymbolFontFallbacks = [
  'Noto Sans',
  'Noto Sans Symbols 2',
  'Segoe UI Symbol',
  'Apple Color Emoji',
  'Noto Color Emoji',
];

TextStyle withSymbolFallback(TextStyle style) {
  return style.copyWith(fontFamilyFallback: kSymbolFontFallbacks);
}

TextStyle appPoppins({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? letterSpacing,
  double? height,
}) {
  return withSymbolFallback(
    GoogleFonts.poppins(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    ),
  );
}

TextTheme applySymbolFallbacksToTextTheme(TextTheme theme) {
  TextStyle? fix(TextStyle? s) =>
      s == null ? null : withSymbolFallback(s);

  return theme.copyWith(
    displayLarge: fix(theme.displayLarge),
    displayMedium: fix(theme.displayMedium),
    displaySmall: fix(theme.displaySmall),
    headlineLarge: fix(theme.headlineLarge),
    headlineMedium: fix(theme.headlineMedium),
    headlineSmall: fix(theme.headlineSmall),
    titleLarge: fix(theme.titleLarge),
    titleMedium: fix(theme.titleMedium),
    titleSmall: fix(theme.titleSmall),
    bodyLarge: fix(theme.bodyLarge),
    bodyMedium: fix(theme.bodyMedium),
    bodySmall: fix(theme.bodySmall),
    labelLarge: fix(theme.labelLarge),
    labelMedium: fix(theme.labelMedium),
    labelSmall: fix(theme.labelSmall),
  );
}
