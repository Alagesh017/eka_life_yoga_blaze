import 'package:flutter/material.dart';

import 'themes/app_colors.dart';
import 'themes/app_fonts.dart';
import 'app_material_color.dart';

class RoundedRectangleButtonStyle extends ButtonStyle {
  RoundedRectangleButtonStyle({
    required Color backgroundColor,
    required Color primary,
    required double minimumHeight,
    required Color disabledBackgroundColor,
    BorderSide? side,
    EdgeInsets? padding,
  }) : super(
          textStyle: _textStyle(),
          foregroundColor: _textColor(primary),
          backgroundColor:
              _backgroundColor(backgroundColor, disabledBackgroundColor),
          minimumSize: _sizeFromHeight(minimumHeight),
          shape: _shape(minimumHeight),
          side: _side(side),
          padding: _padding(padding),
        );

  static WidgetStateProperty<TextStyle>? _textStyle() {
    return ButtonStyleButton.allOrNull<TextStyle>(
      const TextStyle(
          fontSize: 18,
          fontWeight: AppFonts.fontWeightSemibold,
          color: AppColors.primaryButtonTextColor),
    );
  }

  static AppMaterialColor _textColor(Color? color) {
    return AppMaterialColor(
      color,
      AppColors.disabledButtonTextColor,
    );
  }

  static AppMaterialColor _backgroundColor(
      Color? color, Color? disabledBackgroundColor) {
    return AppMaterialColor(
      color,
      disabledBackgroundColor,
    );
  }

  static WidgetStateProperty<BorderSide?>? _side(BorderSide? side) {
    return ButtonStyleButton.allOrNull<BorderSide>(side);
  }

  static WidgetStateProperty<Size?>? _sizeFromHeight(double height) {
    return ButtonStyleButton.allOrNull<Size>(
      Size.fromHeight(height),
    );
  }

  static WidgetStateProperty<OutlinedBorder?>? _shape(double height) {
    return ButtonStyleButton.allOrNull<OutlinedBorder>(
      const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(8),
        ),
      ),
    );
  }

  static WidgetStateProperty<EdgeInsetsGeometry?>? _padding(
      EdgeInsets? padding) {
    return ButtonStyleButton.allOrNull<EdgeInsetsGeometry>(
      padding,
    );
  }
}
