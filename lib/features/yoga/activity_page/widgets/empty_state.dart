// lib/features/yoga/widgets/empty_state.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/activity_page_theme.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.self_improvement,
              size: 80,
              color: ActivityPageTheme.subtleText(context),
            ),
            const SizedBox(height: 16),
            Text(
              "No Activities Found",
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: ActivityPageTheme.bodyText(context),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              "Pick a different date or clear the time filter.",
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: ActivityPageTheme.mutedText(context),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
