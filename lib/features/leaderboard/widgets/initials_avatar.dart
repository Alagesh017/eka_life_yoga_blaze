import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';

class InitialsAvatar extends StatelessWidget {
  final String name;
  final double radius;
  final Color? borderColor;

  const InitialsAvatar({
    super.key,
    required this.name,
    required this.radius,
    this.borderColor,
  });

  String get initials {
    if (name.isEmpty) return '';
    final parts = name.trim().split(' ');
    // Return only first letter of first name
    return parts[0][0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor ?? AppColors.teal300, width: 2),
        gradient: const LinearGradient(
          colors: [AppColors.primaryColor, AppColors.teal400],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: GoogleFonts.poppins(
            color: AppColors.white,
            fontWeight: FontWeight.w800,
            fontSize: radius * 0.8,
          ),
        ),
      ),
    );
  }
}
