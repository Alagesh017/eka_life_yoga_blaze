import 'dart:async';

import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';
import '../navigation/profile_completion_navigation.dart';
import '../profile_completion_status.dart';

/// Floating nudge on home when profile / vitals are still incomplete.
class ProfileCompletionReminderFab extends StatelessWidget {
  const ProfileCompletionReminderFab({super.key});

  @override
  Widget build(BuildContext context) {
    if (!ProfileCompletionStatus.shouldShowHomeReminder()) {
      return const SizedBox.shrink();
    }

    return Material(
      elevation: 8,
      shadowColor: AppColors.tealCyan.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(20),
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          unawaited(ProfileCompletionNavigation.beginWizardFromStart());
        },
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: [Color(0xFF0F766E), Color(0xFF0891B2)],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              const Text(
                'Complete profile\nfor your AI routine',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}