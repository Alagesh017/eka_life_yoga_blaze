import 'package:flutter/material.dart';

/// App-wide inset: content stays above the home indicator / system nav bar only.
/// Top, left, and right stay edge-to-edge (status bar, full-bleed layouts).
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
    var content = child;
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