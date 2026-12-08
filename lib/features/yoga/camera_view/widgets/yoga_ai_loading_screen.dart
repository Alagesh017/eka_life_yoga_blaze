import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../../../widgets/app_loader/app_loading_overlay.dart';
import '../../widgets/yoga_loader_scenario.dart';

/// Full-screen loader while yoga dart logic is fetched from backend.
class YogaAiLoadingScreen extends StatelessWidget {
  const YogaAiLoadingScreen({
    super.key,
    this.yogaTitle,
    this.title = 'Could not load',
    this.subtitle,
    this.onBack,
    this.onRetry,
    this.isLoading = true,
  });

  final String? yogaTitle;
  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final VoidCallback? onRetry;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    const scenario = YogaLoaderScenario.yogaLogic;
    final isError = !isLoading && subtitle != null && subtitle!.isNotEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (isLoading)
            AppLoadingOverlay(
              message: scenario.headline,
              statusLines: yogaTitle != null
                  ? [yogaTitle!, ...scenario.statusLines]
                  : scenario.statusLines,
            )
          else if (isError)
            _YogaLogicErrorView(
              title: title,
              message: subtitle!,
              isDark: isDark,
              onRetry: onRetry,
            ),
          if (onBack != null)
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  onPressed: onBack,
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: isDark ? AppColors.white : AppColors.teal900,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _YogaLogicErrorView extends StatelessWidget {
  const _YogaLogicErrorView({
    required this.title,
    required this.message,
    required this.isDark,
    this.onRetry,
  });

  final String title;
  final String message;
  final bool isDark;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final titleColor = isDark ? AppColors.white : AppColors.teal900;
    final bodyColor =
        isDark ? AppColors.teal200.withValues(alpha: 0.92) : AppColors.teal700;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: const ColoredBox(color: Colors.transparent),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.cloud_off_rounded,
                    size: 56,
                    color: isDark ? AppColors.teal200 : AppColors.teal700,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: bodyColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                  if (onRetry != null) ...[
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try again'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
