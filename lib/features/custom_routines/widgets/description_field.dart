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
  required Color color,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: GoogleFonts.poppins(
        fontSize: 16, color: color, fontWeight: FontWeight.w500),
    hintStyle: GoogleFonts.poppins(
        fontSize: 14, color: CustomRoutineTheme.subtleText(context)),
    prefixIcon: Icon(icon, color: color),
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
      borderSide: BorderSide(color: color, width: 2),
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
    required this.primaryColor,
  });

  final TextEditingController controller;
  final Color primaryColor;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: 4,
      maxLength: 200,
      maxLengthEnforcement: MaxLengthEnforcement.enforced,
      decoration: _dec(
        context: context,
        label: 'Description (optional)',
        hint: 'A quick routine to start the day fresh...',
        icon: Icons.description_outlined,
        color: primaryColor,
      ).copyWith(counterText: ''),
    );
  }
}
