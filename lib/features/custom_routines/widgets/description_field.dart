import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../styles/themes/app_colors.dart';
import '../helpers/custom_routine_theme.dart';

InputDecoration _dec({
  required BuildContext context,
  required String label,
  required String hint,
  required IconData icon,
  required Color iconColor,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: GoogleFonts.poppins(
      fontSize: 14,
      color: CustomRoutineTheme.mutedText(context),
      fontWeight: FontWeight.w500,
    ),
    floatingLabelStyle: GoogleFonts.poppins(
      fontSize: 16,
      color: CustomRoutineTheme.headingText(context),
      fontWeight: FontWeight.w600,
    ),
    hintStyle: GoogleFonts.poppins(
        fontSize: 14, color: CustomRoutineTheme.subtleText(context)),
    prefixIcon: Icon(icon, color: iconColor),
    contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
    filled: true,
    fillColor: CustomRoutineTheme.cardSurface(context),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: CustomRoutineTheme.border(context)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: CustomRoutineTheme.border(context)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: iconColor, width: 2),
    ),
    errorBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: AppColors.red, width: 1),
    ),
    focusedErrorBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: AppColors.red, width: 2),
    ),
  );
}

class DescriptionField extends StatelessWidget {
  const DescriptionField({
    super.key,
    required this.controller,
    required this.accentColor,
  });

  final TextEditingController controller;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: 4,
      maxLength: 200,
      maxLengthEnforcement: MaxLengthEnforcement.enforced,
      style: GoogleFonts.poppins(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: CustomRoutineTheme.headingText(context),
      ),
      decoration: _dec(
        context: context,
        label: 'Description (optional)',
        hint: 'A quick routine to start the day fresh...',
        icon: Icons.description_outlined,
        iconColor: accentColor,
      ).copyWith(counterText: ''),
    );
  }
}
