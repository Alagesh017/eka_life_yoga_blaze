import 'package:flutter/material.dart';

import 'glass_bottom_nav_bar.dart';

/// Keeps page content above the system navigation bar / home indicator.
class FeatureSafeBody extends StatelessWidget {
  const FeatureSafeBody({
    super.key,
    required this.child,
    this.padding,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    Widget content = child;
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }
    return SafeArea(
      top: false,
      left: false,
      right: false,
      bottom: true,
      child: content,
    );
  }
}

/// Bottom padding for scroll views inside the main shell (floating bottom nav).
class FeatureShellScrollPadding {
  FeatureShellScrollPadding._();

  static EdgeInsets list(BuildContext context, {double extra = 16}) {
    return EdgeInsets.only(
      bottom: GlassBottomNavBar.reservedHeight(context) + extra,
    );
  }
}
