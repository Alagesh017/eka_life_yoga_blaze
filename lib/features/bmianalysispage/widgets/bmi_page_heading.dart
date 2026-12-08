import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/profile_flow_theme.dart';

class BmiPageHeading extends StatelessWidget {
  const BmiPageHeading({super.key});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          Text(
            'BMI Analysis',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: (w * 0.055).clamp(20.0, 26.0),
              fontWeight: FontWeight.w700,
              color: ProfileFlowTheme.headingText(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'See how your height and weight relate to healthy ranges',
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