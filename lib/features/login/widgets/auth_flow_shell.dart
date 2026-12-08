import 'package:flutter/material.dart';

import '../../../core/theme/auth_screen_theme.dart';
import 'auth_background.dart';

/// Full-screen auth layout: hero gradient + `girl.png` + scrollable body.
class AuthFlowShell extends StatelessWidget {
  const AuthFlowShell({
    super.key,
    required this.child,
    this.gradientColors,
    this.onBack,
    this.padding = const EdgeInsets.symmetric(horizontal: 24),
  });

  final Widget child;
  final List<Color>? gradientColors;
  final VoidCallback? onBack;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final gradient =
        gradientColors ?? AuthScreenTheme.authHeroGradient(context);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: gradient.first,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AuthBackground(
            gradientColors: gradient,
            imageAsset: 'assets/images/girl.png',
            imageAlignment: Alignment.bottomLeft,
            overlayColor: AuthScreenTheme.pageOverlay(context),
          ),
          SafeArea(
            child: Padding(
              padding: padding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (onBack != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: onBack,
                        icon: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: AuthScreenTheme.textOnHeroBackground(context),
                          size: 22,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: child,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}