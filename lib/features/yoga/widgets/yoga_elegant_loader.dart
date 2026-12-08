import 'package:flutter/material.dart';

import '../../../widgets/app_loader/app_loading_dots.dart';
import '../../../widgets/app_loader/app_loading_overlay.dart';
import 'yoga_loader_scenario.dart';

/// Yoga fetch / camera overlay — delegates to the app-wide loader UI.
class YogaFullScreenLoader extends StatelessWidget {
  const YogaFullScreenLoader({
    super.key,
    required this.scenario,
    this.yogaTitle,
    this.headlineOverride,
    this.messageOverride,
    this.onBack,
  });

  final YogaLoaderScenario scenario;
  final String? yogaTitle;
  final String? headlineOverride;
  final String? messageOverride;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final message = headlineOverride ?? scenario.headline;
    final List<String>? lines;
    if (messageOverride != null) {
      lines = [messageOverride!];
    } else if (yogaTitle != null) {
      lines = [yogaTitle!, ...scenario.statusLines];
    } else {
      lines = scenario.statusLines;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        AppLoadingOverlay(
          message: message,
          statusLines: lines,
        ),
        if (onBack != null)
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
              ),
            ),
          ),
      ],
    );
  }
}

class YogaLoaderOverlay extends StatelessWidget {
  const YogaLoaderOverlay({
    super.key,
    required this.scenario,
    this.yogaTitle,
    this.headlineOverride,
    this.messageOverride,
  });

  final YogaLoaderScenario scenario;
  final String? yogaTitle;
  final String? headlineOverride;
  final String? messageOverride;

  @override
  Widget build(BuildContext context) {
    return YogaFullScreenLoader(
      scenario: scenario,
      yogaTitle: yogaTitle,
      headlineOverride: headlineOverride,
      messageOverride: messageOverride,
    );
  }
}

class YogaInlineLoader extends StatelessWidget {
  const YogaInlineLoader({
    super.key,
    required this.scenario,
    this.yogaTitle,
    this.messageOverride,
  });

  final YogaLoaderScenario scenario;
  final String? yogaTitle;
  final String? messageOverride;

  @override
  Widget build(BuildContext context) {
    return YogaFullScreenLoader(
      scenario: scenario,
      yogaTitle: yogaTitle,
      messageOverride: messageOverride,
    );
  }
}

class YogaLoaderPanel extends StatelessWidget {
  const YogaLoaderPanel({
    super.key,
    required this.scenario,
    this.orbSize = 96,
  });

  final YogaLoaderScenario scenario;
  final double orbSize;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppLoadingDots(),
        const SizedBox(height: 12),
        Text(
          scenario.headline,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
      ],
    );
  }
}
