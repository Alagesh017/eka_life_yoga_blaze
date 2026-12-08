import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/profile_flow_theme.dart';

/// Onboarding-style CTA: transparent fill, theme border, optional arrow.
class EkaFlowCtaButton extends StatelessWidget {
  const EkaFlowCtaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.showArrow = true,
    this.leadingIcon,
    this.isExpanded = false,
    this.width,
    this.height = 52,
    this.isLoading = false,
    this.enabledAppearance,
    this.borderColor,
    this.foregroundColor,
  });

  final String label;
  final VoidCallback? onPressed;

  /// When set, border/text use this instead of [onPressed] for styling.
  final bool? enabledAppearance;
  final bool showArrow;
  final IconData? leadingIcon;
  final bool isExpanded;
  final double? width;
  final double height;
  final bool isLoading;

  /// Defaults to [AppColors.primaryColor] when enabled.
  final Color? borderColor;

  /// Defaults to profile heading text for current theme.
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final looksEnabled = enabledAppearance ?? enabled;
    final fg = foregroundColor ?? ProfileFlowTheme.headingText(context);
    final defaultBorder = looksEnabled
        ? AppColors.primaryColor
        : AppColors.textOnDarkMuted.withValues(alpha: 0.4);
    final resolvedBorder = borderColor ?? defaultBorder;
    final borderColorFinal = looksEnabled
        ? resolvedBorder
        : resolvedBorder.withValues(alpha: 0.45);

    final child = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(32),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: borderColorFinal,
              width: looksEnabled ? 2 : 1,
            ),
          ),
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize:
                    isExpanded ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  if (isLoading)
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: fg,
                      ),
                    )
                  else ...[
                    if (leadingIcon != null) ...[
                      Icon(leadingIcon, color: fg, size: 20),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: fg,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (showArrow) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward_rounded, color: fg, size: 20),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (isExpanded || width == null) {
      return SizedBox(width: double.infinity, child: child);
    }
    return SizedBox(width: width, child: child);
  }
}