import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../shell/home_shell_page.dart';

/// Placeholder until first-time registration screens are ported from Educer.
class CompleteProfilePage extends StatelessWidget {
  const CompleteProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Complete your profile'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Almost there',
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Your account exists but profile details (height, goals, etc.) '
              'still need to be completed. The full onboarding flow from '
              'Educer will land here next.',
              style: GoogleFonts.poppins(
                fontSize: 15,
                height: 1.45,
                color: AppColors.textBody,
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Get.offAll(() => const HomeShellPage()),
                child: const Text('Continue to Home (temporary)'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}