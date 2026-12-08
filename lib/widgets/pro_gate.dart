// lib/widgets/pro_gate.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app/core/config/product_ui_config.dart';
import '../app/navigation/routes/routes.dart';
import '../features/subscription/controller/pro_approval_controller.dart';
import '../features/subscription/controller/subscription_controller.dart';
import '../styles/themes/app_colors.dart';

// ── Feature key → human label / description ───────────────────────────────────

const _kFeatureLabels = <String, String>{
  'ai_analysis': 'AI Pose Camera',
  'premium_routines': 'Premium Routines',
  'games': 'Fitness Games',
  'custom_routines': 'Custom Routines',
  'meditation': 'Meditation & Breathing',
  'step_history': 'Full Step History',
  'full_activity': 'Complete Activity History',
  'leaderboard': 'Leaderboard',
  'yoga': 'Yoga Routines',
};

const _kFeatureDescriptions = <String, String>{
  'ai_analysis':
      'Real-time AI analysis of your poses with instant form corrections.',
  'premium_routines':
      'Access hundreds of premium yoga routines crafted by experts.',
  'games': 'All fitness games unlocked — compete and stay motivated.',
  'custom_routines': 'Build and save unlimited custom workout routines.',
  'meditation': 'Full library of guided meditation and breathing sessions.',
  'step_history':
      'See your complete step history and long-term progress trends.',
  'full_activity': 'Complete activity logs and deep performance insights.',
  'leaderboard': 'Compete on the global leaderboard with all-time rankings.',
};

// ── Approval state helper ─────────────────────────────────────────────────────

/// True when the signed-in user is a re-registration of a previously paid
/// email and needs approval or admin release to get Pro back.
bool _isApprovalPending() {
  if (!Get.isRegistered<ProApprovalController>()) return false;
  return ProApprovalController.to.isPending.value;
}

bool _isApprovalOnHold() {
  if (!Get.isRegistered<ProApprovalController>()) return false;
  return ProApprovalController.to.isOnHold;
}

String _approvalHoldNote() {
  if (!Get.isRegistered<ProApprovalController>()) return '';
  return ProApprovalController.to.holdNote.value.trim();
}

// ── ProGate ───────────────────────────────────────────────────────────────────

/// Wraps a widget and gates it behind the subscription plan.
///
/// Behaviour:
/// - Feature **unlocked** → renders [child] normally.
/// - Feature **locked**, [freeChild] provided → renders [freeChild] (limited version).
/// - Feature **locked**, [hardGate] = false (default) → renders [child] with a
///   teal upgrade banner overlaid at the bottom (soft / limited-access gate).
/// - Feature **locked**, [hardGate] = true → replaces content with a full lock wall.
///
/// When the user has `pro_approval_required=true` (re-registration of a
/// previously-paid email), the banner/lock wall swap their "Upgrade to Pro"
/// CTA for either "Ask for Approval" or a held/waiting state.
class ProGate extends StatelessWidget {
  final String featureKey;
  final Widget child;
  final Widget? freeChild;
  final String? featureLabel;
  final bool hardGate;

  const ProGate({
    super.key,
    required this.featureKey,
    required this.child,
    this.freeChild,
    this.featureLabel,
    this.hardGate = false,
  });

  String get _label =>
      featureLabel ?? (_kFeatureLabels[featureKey] ?? featureKey);

  @override
  Widget build(BuildContext context) {
    if (ProductUiConfig.hideSubscriptionUi) return child;
    return Obx(() {
      // Re-read approval state reactively so the gate rebuilds the moment
      // auto-approve completes.
      _isApprovalPending();
      if (SubscriptionController.hasFeature(featureKey)) return child;
      if (freeChild != null) return freeChild!;
      if (hardGate) return _LockWall(label: _label);
      return Stack(
        children: [
          child,
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _UpgradeBanner(label: _label),
          ),
        ],
      );
    });
  }
}

// ── ProBadge ──────────────────────────────────────────────────────────────────

/// Overlays a compact "PRO" lock badge on any widget (e.g., a card or tile).
/// Tapping it opens the [ProUpgradeSheet].
class ProBadge extends StatelessWidget {
  final String featureKey;
  final Widget child;
  final String? featureLabel;

  const ProBadge({
    super.key,
    required this.featureKey,
    required this.child,
    this.featureLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (ProductUiConfig.hideSubscriptionUi) return child;
    return Obx(() {
      _isApprovalPending();
      if (SubscriptionController.hasFeature(featureKey)) return child;
      return Stack(
        children: [
          child,
          Positioned(
            top: 6,
            right: 6,
            child: GestureDetector(
              onTap: () => ProUpgradeSheet.show(context, featureKey,
                  featureLabel: featureLabel),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.tealStart, AppColors.tealMid],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryColor.withValues(alpha: 0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_rounded,
                        color: AppColors.white, size: 10),
                    const SizedBox(width: 3),
                    Text(
                      'PRO',
                      style: GoogleFonts.poppins(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: AppColors.white,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}

// ── ProUpgradeSheet ───────────────────────────────────────────────────────────

/// Shows a modal bottom sheet upgrade prompt.
///
/// Use this when a button/tap needs to be gated without wrapping the whole widget:
/// ```dart
/// onTap: () {
///   if (!SubscriptionController.hasFeature('ai_analysis')) {
///     ProUpgradeSheet.show(context, 'ai_analysis');
///     return;
///   }
///   // proceed normally
/// },
/// ```
class ProUpgradeSheet {
  const ProUpgradeSheet._();

  static void show(
    BuildContext context,
    String featureKey, {
    String? featureLabel,
  }) {
    if (ProductUiConfig.hideSubscriptionUi) return;
    final label = featureLabel ?? _kFeatureLabels[featureKey] ?? featureKey;
    final desc = _kFeatureDescriptions[featureKey] ??
        'Upgrade to Pro to unlock full access to this feature.';

    showModalBottomSheet(
      context: context,
      sheetAnimationStyle: AnimationStyle.noAnimation,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _UpgradeSheetBody(label: label, description: desc),
    );
  }
}

// ── Private widgets ───────────────────────────────────────────────────────────

class _LockWall extends StatelessWidget {
  final String label;
  const _LockWall({required this.label});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Obx(() {
              final approvalPending = _isApprovalPending();
              final approvalOnHold = _isApprovalOnHold();
              final holdNote = _approvalHoldNote();
              final hasActivePlan = SubscriptionController.hasSubscription;
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppColors.primaryColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      approvalPending
                          ? Icons.workspace_premium_rounded
                          : Icons.lock_rounded,
                      color: AppColors.primaryColor,
                      size: 48,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    approvalOnHold
                        ? 'Access on Hold'
                        : approvalPending
                            ? 'Restore $label'
                            : label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.headingColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    approvalOnHold
                        ? 'Your Pro access is waiting for admin release. '
                            'You can use Pro again once the admin releases it.'
                        : approvalPending
                            ? 'Welcome back! We found your previous Pro plan. '
                                'Tap below to restore access — no payment needed.'
                            : (hasActivePlan
                                ? 'This feature is available on higher plans.\nUpgrade to unlock unlimited access.'
                                : 'This feature is available on our plans.\nSelect a plan to unlock unlimited access.'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: AppColors.grey600,
                      height: 1.55,
                    ),
                  ),
                  if (approvalPending && holdNote.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _HoldNoteCard(note: holdNote),
                  ],
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: approvalPending
                        ? const _AskForApprovalButton()
                        : ElevatedButton.icon(
                            onPressed: () =>
                                context.push(Routes.subscriptionPlan),
                            icon: const Icon(Icons.upgrade_rounded, size: 20),
                            label: Text(
                              hasActivePlan ? 'Upgrade to Pro' : 'Select a Plan',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryColor,
                              foregroundColor: AppColors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: Text(
                      'Go back',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppColors.grey600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _UpgradeBanner extends StatelessWidget {
  final String label;
  const _UpgradeBanner({required this.label});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final approvalPending = _isApprovalPending();
      final approvalOnHold = _isApprovalOnHold();
      final hasActivePlan = SubscriptionController.hasSubscription;
      return Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.tealStart, AppColors.tealMid],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryColor.withValues(alpha: 0.45),
              blurRadius: 18,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              approvalPending
                  ? Icons.verified_user_rounded
                  : Icons.workspace_premium_rounded,
              color: AppColors.goldyellow,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    approvalOnHold
                        ? 'Pro access on hold'
                        : approvalPending
                            ? 'Restore your $label access'
                            : (hasActivePlan
                                ? 'Unlock Full $label'
                                : 'Get $label Access'),
                    style: GoogleFonts.poppins(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    approvalOnHold
                        ? 'Waiting for admin release'
                        : approvalPending
                            ? 'Previous Pro plan detected — one-tap restore'
                            : (hasActivePlan
                                ? 'You\'re on a plan — upgrade for unlimited access'
                                : 'Select a plan to unlock full access'),
                    style: GoogleFonts.poppins(
                      color: AppColors.white.withValues(alpha: 0.8),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (approvalPending)
              _InlineAskForApprovalChip()
            else
              GestureDetector(
                onTap: () => context.push(Routes.subscriptionPlan),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    hasActivePlan ? 'Upgrade' : 'Select Plan',
                    style: GoogleFonts.poppins(
                      color: AppColors.primaryColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
}

class _UpgradeSheetBody extends StatelessWidget {
  final String label;
  final String description;
  const _UpgradeSheetBody({required this.label, required this.description});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final approvalPending = _isApprovalPending();
      final approvalOnHold = _isApprovalOnHold();
      final holdNote = _approvalHoldNote();
      final hasActivePlan = SubscriptionController.hasSubscription;
      return Container(
        padding: EdgeInsets.fromLTRB(
            24, 8, 24, MediaQuery.of(context).viewInsets.bottom + 32),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppColors.grey300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.primaryColor,
                size: 36,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              approvalOnHold
                  ? 'Approval Pending'
                  : approvalPending
                      ? 'One-tap Restore'
                      : (hasActivePlan ? 'Pro Feature' : 'Premium Feature'),
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.goldyellow,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.headingColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              approvalPending
                  ? approvalOnHold
                      ? 'Your Pro access is on hold. You can use Pro again '
                          'after the admin releases your subscription.'
                      : 'Your previous Pro subscription is still on file. Tap '
                          '"Ask for Approval" to get instant access — no payment.'
                  : (hasActivePlan
                      ? description
                      : 'This feature is available on our premium plans.\nSelect a plan to unlock full access.'),
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: AppColors.grey600,
                height: 1.5,
              ),
            ),
            if (approvalPending && holdNote.isNotEmpty) ...[
              const SizedBox(height: 14),
              _HoldNoteCard(note: holdNote),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: approvalPending
                  ? _AskForApprovalButton(
                      onDone: (ok) {
                        if (ok && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                    )
                  : ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        context.push(Routes.subscriptionPlan);
                      },
                      icon: const Icon(Icons.upgrade_rounded, size: 20),
                      label: Text(
                        hasActivePlan ? 'Upgrade to Pro' : 'Select a Plan',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Maybe later',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppColors.grey600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

// ── Reusable "Ask for Approval" CTAs ─────────────────────────────────────────

class _HoldNoteCard extends StatelessWidget {
  final String note;
  const _HoldNoteCard({required this.note});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded,
              size: 18, color: Colors.orange.shade800),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              note,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.orange.shade900,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-width primary button used in [_LockWall] and [_UpgradeSheetBody].
/// Calls [ProApprovalController.submitApproval]; when [onDone] is provided
/// it's invoked with the success flag (used by the sheet to dismiss
/// itself on success).
class _AskForApprovalButton extends StatelessWidget {
  final ValueChanged<bool>? onDone;
  const _AskForApprovalButton({this.onDone});

  @override
  Widget build(BuildContext context) {
    final controller = ProApprovalController.to;
    return Obx(() {
      final loading = controller.isSubmitting.value;
      final onHold = controller.isOnHold;
      return ElevatedButton.icon(
        onPressed: loading || onHold
            ? null
            : () async {
                final ok = await controller.submitApproval(context);
                onDone?.call(ok);
              },
        icon: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
                ),
              )
            : Icon(
                onHold
                    ? Icons.hourglass_top_rounded
                    : Icons.verified_user_rounded,
                size: 20,
              ),
        label: Text(
          loading
              ? 'Requesting…'
              : onHold
                  ? 'Waiting for Admin Release'
                  : 'Ask for Approval',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryColor,
          foregroundColor: AppColors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    });
  }
}

/// Compact chip variant rendered inside the soft [_UpgradeBanner].
class _InlineAskForApprovalChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final controller = ProApprovalController.to;
    return Obx(() {
      final loading = controller.isSubmitting.value;
      final onHold = controller.isOnHold;
      return GestureDetector(
        onTap:
            loading || onHold ? null : () => controller.submitApproval(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading) ...[
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.primaryColor),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                loading
                    ? 'Working…'
                    : onHold
                        ? 'On Hold'
                        : 'Ask Approval',
                style: GoogleFonts.poppins(
                  color: AppColors.primaryColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
