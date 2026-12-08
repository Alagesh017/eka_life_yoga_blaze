import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';

enum SocialProvider { google, apple }

class SocialCircleButton extends StatelessWidget {
  const SocialCircleButton({
    super.key,
    required this.provider,
    required this.onTap,
  });

  final SocialProvider provider;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (String label, IconData icon) = switch (provider) {
      SocialProvider.google => ('G', Icons.g_mobiledata_rounded),
      SocialProvider.apple => ('', Icons.apple),
    };

    return Material(
      color: AppColors.surfaceDark,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 52,
          height: 52,
          child: Center(
            child: provider == SocialProvider.google
                ? Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  )
                : Icon(icon, color: AppColors.white, size: 26),
          ),
        ),
      ),
    );
  }
}