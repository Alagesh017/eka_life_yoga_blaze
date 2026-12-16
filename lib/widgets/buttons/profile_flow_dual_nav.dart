import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/profile_flow_theme.dart';
import 'eka_flow_cta_button.dart';

/// Profile wizard footer: Back (grey border) | Next (brand border) in one row.
class ProfileFlowDualNav extends StatelessWidget {
  const ProfileFlowDualNav({
    super.key,
    required this.nextLabel,
    required this.onNext,
    this.onBack,
    this.showBack = true,
    this.showSkip = false,
    this.skipLabel = 'Skip now',
    this.onSkip,
    this.nextEnabledAppearance,
    this.isLoading = false,
    this.height = 52,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 16),
  });

  final String nextLabel;
  final VoidCallback? onNext;
  final VoidCallback? onBack;
  final bool showBack;
  final bool showSkip;
  final String skipLabel;
  final VoidCallback? onSkip;
  final bool? nextEnabledAppearance;
  final bool isLoading;
  final double height;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final fg = ProfileFlowTheme.headingText(context);
    final backBorder = AppColors.grey400;

    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (showBack) ...[
            Expanded(
              child: EkaFlowCtaButton(
                label: 'Back',
                showArrow: false,
                leadingIcon: Icons.arrow_back_rounded,
                borderColor: backBorder,
                foregroundColor: fg,
                height: height,
                onPressed: onBack,
              ),
            ),
            const SizedBox(width: 12),
          ] else if (showSkip) ...[
            Expanded(
              child: EkaFlowCtaButton(
                label: skipLabel,
                showArrow: false,
                borderColor: backBorder,
                foregroundColor: fg,
                height: height,
                onPressed: onSkip,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: EkaFlowCtaButton(
              label: nextLabel,
              isExpanded: true,
              borderColor: AppColors.primaryColor,
              foregroundColor: fg,
              height: height,
              showArrow: true,
              isLoading: isLoading,
              enabledAppearance: nextEnabledAppearance,
              onPressed: onNext,
            ),
          ),
        ],
      ),
    );
  }
}