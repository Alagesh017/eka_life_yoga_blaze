import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/profile_flow_theme.dart';

class BMRPageHeading extends StatelessWidget {
  const BMRPageHeading({super.key});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Text(
            'Basal Metabolic Rate',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: (w * 0.055).clamp(20.0, 26.0),
              fontWeight: FontWeight.w700,
              color: ProfileFlowTheme.headingText(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Confirm your details to estimate daily calories at rest',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 13,
              height: 1.4,
              color: ProfileFlowTheme.mutedText(context),
            ),
          ),
        ],
      ),
    );
  }
}