import 'package:flutter/material.dart';

class AuthBackground extends StatelessWidget {
  const AuthBackground({
    super.key,
    required this.gradientColors,
    this.begin = Alignment.topRight,
    this.end = Alignment.bottomLeft,
    this.imageAsset,
    this.imageAlignment = Alignment.bottomLeft,
    this.imageFit = BoxFit.contain,
    this.overlayColor,
  });

  final List<Color> gradientColors;
  final Alignment begin;
  final Alignment end;
  final String? imageAsset;
  final Alignment imageAlignment;
  final BoxFit imageFit;
  final Color? overlayColor;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: begin,
          end: end,
        ),
      ),
      child: Stack(
        children: [
          if (imageAsset != null)
            Positioned.fill(
              child: Image.asset(
                imageAsset!,
                fit: imageFit,
                alignment: imageAlignment,
                gaplessPlayback: true,
              ),
            ),
          if (overlayColor != null)
            Positioned.fill(child: ColoredBox(color: overlayColor!)),
        ],
      ),
    );
  }
}