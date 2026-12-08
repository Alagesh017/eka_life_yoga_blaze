import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';
import '../../../utils/validations/input_formatters.dart';
import '../../../utils/validations/validator.dart';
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

class RoutineNameField extends StatelessWidget {
  const RoutineNameField({
    super.key,
    required this.controller,
    required this.primaryColor,
    this.autovalidateMode,
  });

  final TextEditingController controller;
  final Color primaryColor;
  final AutovalidateMode? autovalidateMode;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      inputFormatters: nameInputFormatters,
      autovalidateMode: autovalidateMode, // can be null to inherit Form's mode
      decoration: _dec(
        context: context,
        label: 'Routine Name',
        hint: 'e.g., Morning Energy Flow',
        icon: Icons.spa_outlined,
        color: primaryColor,
      ),
      validator: nameValidator,
    );
  }
}
