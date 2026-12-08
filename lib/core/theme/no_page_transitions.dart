import 'package:flutter/material.dart';

/// Instant [MaterialPageRoute] / [CupertinoPageRoute] transitions (no slide/fade).
class NoTransitionsPageTransitionsBuilder extends PageTransitionsBuilder {
  const NoTransitionsPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      child;
}

const PageTransitionsTheme kNoPageTransitionsTheme = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: NoTransitionsPageTransitionsBuilder(),
    TargetPlatform.iOS: NoTransitionsPageTransitionsBuilder(),
    TargetPlatform.macOS: NoTransitionsPageTransitionsBuilder(),
    TargetPlatform.windows: NoTransitionsPageTransitionsBuilder(),
    TargetPlatform.linux: NoTransitionsPageTransitionsBuilder(),
    TargetPlatform.fuchsia: NoTransitionsPageTransitionsBuilder(),
  },
);