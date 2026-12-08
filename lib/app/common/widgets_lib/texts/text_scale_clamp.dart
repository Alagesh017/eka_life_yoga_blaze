// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

class TextScaleClamp extends StatelessWidget {
  const TextScaleClamp({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mediaQueryData = MediaQuery.of(context);
    final num constrainedTextScaleFactor =
        // ignore: duplicate_ignore
        // ignore: deprecated_member_use
        mediaQueryData.textScaleFactor.clamp(1.0, 1.3);

    return MediaQuery(
      data: mediaQueryData.copyWith(
        textScaleFactor: constrainedTextScaleFactor as double?,
      ),
      child: child,
    );
  }
}
