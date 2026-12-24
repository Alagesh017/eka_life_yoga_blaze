import 'package:flutter/material.dart';

/// Full-width camera stage (70% screen height), letterboxed on black — matches legacy app.
class YogaBlazeCameraStage extends StatelessWidget {
  const YogaBlazeCameraStage({super.key, required this.child});

  static const double heightFraction = 0.7;

  final Widget child;

  static Size frameSize(Size screen) {
    if (screen.width <= 0 || screen.height <= 0) return Size.zero;
    return Size(screen.width, screen.height * heightFraction);
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final size = frameSize(screen);
    if (size == Size.zero) return const SizedBox.shrink();

    return Center(
      child: SizedBox(width: size.width, height: size.height, child: child),
    );
  }
}
