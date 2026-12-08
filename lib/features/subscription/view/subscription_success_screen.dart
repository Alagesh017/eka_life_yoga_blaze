// lib/features/subscription/view/subscription_success_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/core/config/globals.dart';
import '../../../app/navigation/routes/routes.dart';
import '../../../styles/themes/app_colors.dart';
import '../../../styles/themes/app_typography.dart';
import 'helpers/subscription_theme.dart';

class SubscriptionSuccessScreen extends StatelessWidget {
  const SubscriptionSuccessScreen({super.key});

  String get _planName => Globals.sharedPreferences.getString('plan_name') ?? 'Pro';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SubscriptionTheme.scaffoldBackground(context),
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),

                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SubscriptionTheme.brandGradientFor(context),
                    ),
                    child: const Icon(
                      Icons.workspace_premium_rounded,
                      color: AppColors.white,
                      size: 58,
                    ),
                  ),

                  const SizedBox(height: 32),

                  Text(
                    '🎉 Welcome to $_planName!',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: SubscriptionTheme.primaryText(context),
                      letterSpacing: 0.2,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Your subscription is now active.\nEnjoy full access to all Eka Life Yoga features!',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: SubscriptionTheme.secondaryText(context),
                      height: 1.6,
                    ),
                  ),

                  const SizedBox(height: 40),

                  _buildHighlight(
                    context,
                    Icons.self_improvement_rounded,
                    'All Yoga Routines Unlocked',
                  ),
                  _buildHighlight(
                    context,
                    Icons.camera_alt_rounded,
                    'AI Pose Camera Active',
                  ),
                  _buildHighlight(
                    context,
                    Icons.sports_esports_rounded,
                    'All Games Available',
                  ),
                  _buildHighlight(
                    context,
                    Icons.spa_rounded,
                    'Meditation & Breathing',
                  ),

                  const Spacer(),

                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: SubscriptionTheme.brandGradientFor(context),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryColor.withValues(alpha: 0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Material(
                      color: AppColors.transparent,
                      child: InkWell(
                        onTap: () => context.go(Routes.yogaHome),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          height: 56,
                          alignment: Alignment.center,
                          child: Text(
                            'Start Your Journey  \u2192',
                            style: appPoppins(
                              color: AppColors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlight(BuildContext context, IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primaryColor, size: 20),
          ),
          const SizedBox(width: 14),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: SubscriptionTheme.primaryText(context),
            ),
          ),
          const Spacer(),
          const Icon(Icons.check_circle_rounded, color: AppColors.green, size: 20),
        ],
      ),
    );
  }
}
