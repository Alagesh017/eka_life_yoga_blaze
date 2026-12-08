import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';

/// CTA with the brand indigo → purple → cyan gradient border and fill.
class EkaGradientButton extends StatelessWidget {
  const EkaGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isExpanded = true,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isExpanded;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    final content = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: BoxDecoration(
            gradient: enabled
                ? AppColors.brandGradient
                : LinearGradient(
                    colors: [
                      AppColors.disabledButtonColor,
                      AppColors.disabledButtonColor,
                    ],
                  ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Container(
            alignment: Alignment.center,
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: enabled
                    ? AppColors.white
                    : AppColors.disabledButtonTextColor,
              ),
            ),
          ),
        ),
      ),
    );

    if (isExpanded) {
      return SizedBox(width: double.infinity, child: content);
    }
    return content;
  }
}