import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';

class LoginGradientOutlineButton extends StatelessWidget {
  const LoginGradientOutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  static const Gradient _borderGradient = LinearGradient(
    colors: [
      Color(0xFF9B5CFF),
      Color(0xFFFF5BB5),
      Color(0xFFFF9B4A),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        gradient: enabled ? _borderGradient : null,
        color: enabled ? null : AppColors.disabledFill,
      ),
      child: Padding(
        padding: const EdgeInsets.all(1.5),
        child: Material(
          color: AppColors.black,
          borderRadius: BorderRadius.circular(40),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(40),
            child: SizedBox(
              height: 52,
              child: Center(
                child: loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[
                            Icon(icon, color: AppColors.white, size: 22),
                            const SizedBox(width: 10),
                          ],
                          Text(
                            label,
                            style: GoogleFonts.poppins(
                              color: AppColors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}