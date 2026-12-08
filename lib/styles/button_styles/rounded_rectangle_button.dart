// ignore_for_file: use_key_in_widget_constructors

import '../../styles/themes/app_colors.dart';
import '../../styles/rounded_rectangle_button_style.dart';
import 'package:flutter/material.dart';

class RoundedRectangleButton extends StatelessWidget {
  final double height;
  final VoidCallback? onPressed;
  final String text;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? disabledBackgroundColor;
  final BorderSide? side;

  const RoundedRectangleButton({
    required this.onPressed,
    required this.text,
    required this.height,
    required this.backgroundColor,
    required this.foregroundColor,
    this.disabledBackgroundColor = AppColors.disabledButtonColor,
    this.side,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: _style(),
      child: Text(text),
    );
  }

  ButtonStyle _style() {
    return RoundedRectangleButtonStyle(
      backgroundColor: backgroundColor,
      primary: foregroundColor,
      minimumHeight: height,
      disabledBackgroundColor: disabledBackgroundColor!,
      side: side,
    );
  }
}
