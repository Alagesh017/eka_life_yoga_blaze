import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_brand.dart';
import '../../../core/theme/app_colors.dart';

class AuthLogo extends StatelessWidget {
  const AuthLogo({
    super.key,
    required this.assetPath,
    required this.height,
  });

  final String assetPath;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      height: height,
      errorBuilder: (_, __, ___) {
        return Text(
          AppBrand.fullName,
          style: GoogleFonts.poppins(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.white,
          ),
        );
      },
    );
  }
}