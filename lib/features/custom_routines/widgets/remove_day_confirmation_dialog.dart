import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';

class RemoveDayConfirmationDialog extends StatelessWidget {
  const RemoveDayConfirmationDialog({
    super.key,
    required this.dayName,
    required this.yogaCount,
  });

  final String dayName;
  final int yogaCount;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Remove $dayName?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
      content: Text(
        'This day has $yogaCount yoga pose${yogaCount == 1 ? '' : 's'}. Are you sure you want to remove it?',
        style: GoogleFonts.poppins(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('Cancel', style: GoogleFonts.poppins()),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(backgroundColor: AppColors.red),
          child: Text('Remove',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
