import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DiscardChangesDialog extends StatelessWidget {
  const DiscardChangesDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Discard changes?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
      content: Text(
        'You have unsaved additions/changes. Do you want to close without saving?',
        style: GoogleFonts.poppins(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('Cancel', style: GoogleFonts.poppins()),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text('Discard',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
