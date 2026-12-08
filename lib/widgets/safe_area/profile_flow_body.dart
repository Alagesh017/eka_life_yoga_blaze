import 'package:flutter/material.dart';

/// Profile onboarding screens — inset below status bar (no top app bar).
class ProfileFlowBody extends StatelessWidget {
  const ProfileFlowBody({
    super.key,
    required this.child,
    this.padding,
    this.extraTop = 8,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double extraTop;

  @override
  Widget build(BuildContext context) {
    var content = child;
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }
    return SafeArea(
      top: true,
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(top: extraTop),
        child: content,
      ),
    );
  }
}