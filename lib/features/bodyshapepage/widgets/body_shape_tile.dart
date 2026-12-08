import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/profile_flow_theme.dart';

class BodyShapeTitle extends StatelessWidget {
  const BodyShapeTitle({super.key});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Text(
        'Select Your Body Shape',
        textAlign: TextAlign.center,
        style: GoogleFonts.poppins(
          fontSize: (w * 0.055).clamp(18.0, 24.0),
          fontWeight: FontWeight.w700,
          color: ProfileFlowTheme.headingText(context),
        ),
      ),
    );
  }
}
