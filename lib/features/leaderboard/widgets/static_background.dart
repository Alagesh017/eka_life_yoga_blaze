import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../styles/themes/app_colors.dart';

class StaticBackground extends StatelessWidget {
  final Color color1;
  final Color color2;

  const StaticBackground({
    super.key,
    required this.color1,
    required this.color2,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topCenter,
              radius: 1.2,
              colors: [color1, color2],
            ),
          ),
        ),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
          child: Container(color: AppColors.black.withValues(alpha: 0.05)),
        ),
      ],
    );
  }
}
