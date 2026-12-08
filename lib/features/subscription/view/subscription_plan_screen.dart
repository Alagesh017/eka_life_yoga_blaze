// lib/features/subscription/view/subscription_plan_screen.dart
// ignore_for_file: use_build_context_synchronously, unused_element

import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/core/org/org_membership_prefs.dart';
import '../../../app/navigation/routes/routes.dart';
import '../../../styles/themes/app_colors.dart';
import 'helpers/subscription_theme.dart';
import '../controller/pro_approval_controller.dart';
import '../controller/subscription_controller.dart';
import '../model/subscription_plan_model.dart';
import '../service/org_b2b_subscription_service.dart';
import '../service/store_purchase_service.dart';
import '../service/subscription_service.dart';

// ── Feature icon map ──────────────────────────────────────────────────────────
const _kFeatureIcons = <String, IconData>{
  'yoga': Icons.self_improvement_rounded,
  'games': Icons.sports_esports_rounded,
  'premium_routines': Icons.star_rounded,
  'ai_analysis': Icons.camera_enhance_rounded,
  'meditation': Icons.spa_rounded,
  'step_history': Icons.directions_walk_rounded,
  'full_activity': Icons.bar_chart_rounded,
  'leaderboard': Icons.emoji_events_rounded,
  'custom_routines': Icons.tune_rounded,
};

// ── Currency helper ───────────────────────────────────────────────────────────
// All prices are shown in ₹ (Rupees). If the label already contains a "$"
// (legacy formatting from the backend) it is swapped for "₹"; otherwise the
// symbol is prefixed on to the numeric part.
String _toRupeeLabel(String raw) {
  if (raw.contains('₹')) return raw;
  if (raw.contains('\$')) return raw.replaceAll('\$', '₹');
  return '₹$raw';
}

/// Pulls the first numeric amount out of a price label, e.g. "₹389/Month"
/// -> 389.0. Used only for on-screen discount math.
double? _parseAmount(String label) {
  final match = RegExp(r'[\d,]+(\.\d+)?').firstMatch(label);
  if (match == null) return null;
  return double.tryParse(match.group(0)!.replaceAll(',', ''));
}

// ── Color helpers ─────────────────────────────────────────────────────────────
Color _darken(Color color, [double amount = .12]) {
  final hsl = HSLColor.fromColor(color);
  return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
}

// ── Plan-end-date helpers ─────────────────────────────────────────────────────
DateTime? _planEndDateTime(
  String? endDate,
  String? endTime, {
  String? expiresAtUtc,
}) {
  return SubscriptionController.parseSubscriptionExpiry(
    endDate: endDate,
    endTime: endTime,
    expiresAtUtc: expiresAtUtc,
  );
}

bool _isPlanExpired(
  String? endDate,
  String? endTime,
  DateTime now, {
  String? expiresAtUtc,
}) {
  final end = _planEndDateTime(endDate, endTime, expiresAtUtc: expiresAtUtc);
  if (end == null) return false; // Null means lifetime, never expires
  return !end.isAfter(now);
}

/// "2d 03h 14m 08s left" / "14m 08s left" / "Expired"
String _formatTimeLeft(
  String? endDate,
  String? endTime,
  DateTime now, {
  String? expiresAtUtc,
}) {
  final end = _planEndDateTime(endDate, endTime, expiresAtUtc: expiresAtUtc);
  if (end == null) return '—';
  final diff = end.difference(now);
  if (diff.isNegative) return 'Expired';

  final days = diff.inDays;
  final hours = diff.inHours % 24;
  final minutes = diff.inMinutes % 60;
  final seconds = diff.inSeconds % 60;

  String twoDigits(int value) => value.toString().padLeft(2, '0');

  if (days >= 1) {
    return '${days}d ${twoDigits(hours)}h ${twoDigits(minutes)}m ${twoDigits(seconds)}s left';
  } else if (hours >= 1) {
    return '${hours}h ${twoDigits(minutes)}m ${twoDigits(seconds)}s left';
  } else if (minutes >= 1) {
    return '${minutes}m ${twoDigits(seconds)}s left';
  }
  return '${seconds}s left';
}

bool _isExpiringSoon(
  String? endDate,
  String? endTime,
  DateTime now, {
  String? expiresAtUtc,
}) {
  final end = _planEndDateTime(endDate, endTime, expiresAtUtc: expiresAtUtc);
  if (end == null) return false;
  final diff = end.difference(now);
  return !diff.isNegative && diff.inHours < 24;
}

// ── Page controller (GetX) ────────────────────────────────────────────────────
class _SubscriptionPlanPageController extends GetxController {
  final isProcessing = false.obs;
  final pendingPlan = Rxn<SubscriptionPlanModel>();
  final currentPage = 0.obs;
  late final PageController pageController;

  @override
  void onInit() {
    super.onInit();
    pageController = PageController(viewportFraction: 0.92);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}

class SubscriptionPlanScreen extends StatefulWidget {
  const SubscriptionPlanScreen({super.key});

  @override
  State<SubscriptionPlanScreen> createState() => _SubscriptionPlanScreenState();
}

class _SubscriptionPlanScreenState extends State<SubscriptionPlanScreen> {
  bool _didInitDefaultPage = false;
  final _orgB2bService = OrgB2bSubscriptionService();
  final _subscriptionService = SubscriptionService();

  bool get _orgB2bMode => OrgMembershipPrefs.showOrgB2bSubscriptionInApp;

  String get _orgStartDate => DateTime.now().toIso8601String().substring(0, 10);

  String _orgEndDateIso(SubscriptionPlanModel plan) {
    final start = DateTime.tryParse(_orgStartDate);
    if (start == null) return _orgStartDate;
    late DateTime end;
    switch (plan.billingCycle) {
      case 'yearly':
        end = DateTime(start.year + 1, start.month, start.day);
        break;
      case 'one_time':
        end = DateTime(start.year + 100, start.month, start.day);
        break;
      case 'custom_days':
        final days = plan.durationDays ?? 1;
        end = start.add(Duration(days: days < 1 ? 1 : days));
        break;
      default:
        end = DateTime(start.year, start.month + 1, start.day);
    }
    return '${end.year.toString().padLeft(4, '0')}-'
        '${end.month.toString().padLeft(2, '0')}-'
        '${end.day.toString().padLeft(2, '0')}';
  }

  SubscriptionController get _ctrl {
    if (Get.isRegistered<SubscriptionController>()) {
      return Get.find<SubscriptionController>();
    }
    return Get.put(SubscriptionController());
  }

  StorePurchaseService get _store {
    if (Get.isRegistered<StorePurchaseService>()) {
      return Get.find<StorePurchaseService>();
    }
    return Get.put(StorePurchaseService());
  }

  _SubscriptionPlanPageController get _pageCtrl {
    if (Get.isRegistered<_SubscriptionPlanPageController>()) {
      return Get.find<_SubscriptionPlanPageController>();
    }
    return Get.put(_SubscriptionPlanPageController());
  }

  @override
  void initState() {
    super.initState();
    _didInitDefaultPage = false;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (OrgMembershipPrefs.hidePersonalSubscription && !_orgB2bMode) {
        if (mounted) context.pop();
        return;
      }
      _ctrl.loadPlans();
    });
  }

  @override
  void dispose() {
    if (Get.isRegistered<_SubscriptionPlanPageController>()) {
      Get.delete<_SubscriptionPlanPageController>();
    }
    super.dispose();
  }

  /// Jumps the pager to the user's current plan the first time plans +
  /// subscription data are both available.
  void _maybeSelectDefaultPage(
    List<SubscriptionPlanModel> plans,
    int? activePlanId,
  ) {
    if (_didInitDefaultPage || plans.isEmpty) return;
    _didInitDefaultPage = true;

    var index = 0;
    if (activePlanId != null) {
      final idx = plans.indexWhere((p) => p.id == activePlanId);
      if (idx != -1) index = idx;
    }
    final target = plans[index];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pc = _pageCtrl.pageController;
      if (pc.hasClients && pc.page?.round() != index) {
        pc.jumpToPage(index);
      }
      _pageCtrl.currentPage.value = index;
      _ctrl.selectPlan(target);
    });
  }

  // ── Payment handlers ──────────────────────────────────────────────────────

  Future<void> _onContinue(
      BuildContext context, SubscriptionPlanModel plan) async {
    _ctrl.selectPlan(plan);
    _pageCtrl.isProcessing.value = true;
    // While a store purchase is in flight we keep the spinner on; it is
    // cleared by the purchase-stream handler.
    var keepProcessing = false;
    try {
      if (plan.isFree) {
        await _handleFreePlan(context, plan);
      } else {
        keepProcessing = await _handleProPlan(context, plan);
      }
    } finally {
      if (!keepProcessing) _pageCtrl.isProcessing.value = false;
    }
  }

  Future<void> _handleFreePlan(
      BuildContext context, SubscriptionPlanModel plan) async {
    if (_orgB2bMode) {
      await _activateOrgPlan(context, plan);
      return;
    }
    final ok = await _subscriptionService.activateFreePlan(plan.id);
    if (ok) {
      await _ctrl.saveSubscriptionLocally(
          isPro: false, planName: plan.name, features: plan.features);
      if (context.mounted) context.go(Routes.yogaHome);
    } else {
      _showError(context, 'Could not activate free plan. Please try again.');
    }
  }

  Future<void> _activateOrgPlan(
      BuildContext context, SubscriptionPlanModel plan) async {
    final ok = await _orgB2bService.directSubscribe(
      planId: plan.id,
      startDate: _orgStartDate,
      endDate: _orgEndDateIso(plan),
    );
    if (ok != null) {
      await _afterOrgB2bActivated(context);
    } else {
      _showError(context, 'Could not activate organisation plan.');
    }
  }

  Future<void> _afterOrgB2bActivated(BuildContext context) async {
    await _ctrl.loadPlans();
    if (context.mounted) context.go(Routes.subscriptionSuccess);
  }

  /// Returns true when a store purchase was started and the spinner should
  /// stay on until the purchase stream reports a result.
  Future<bool> _handleProPlan(
      BuildContext context, SubscriptionPlanModel plan) async {
    if (_orgB2bMode) {
      await _activateOrgPlan(context, plan);
      return false;
    }

    if (!Platform.isAndroid && !Platform.isIOS) {
      _showError(
          context, 'In-app purchases are only available on Android and iOS.');
      return false;
    }

    _pageCtrl.pendingPlan.value = plan;
    final result = await _store.purchasePlan(plan);
    switch (result) {
      case PurchaseStartResult.started:
        return true;
      case PurchaseStartResult.storeUnavailable:
        _showError(
            context, 'App store billing is not available on this device.');
        break;
      case PurchaseStartResult.missingProductId:
        _showError(
          context,
          'This plan is not configured for in-app purchase yet. Please try again later.',
        );
        break;
      case PurchaseStartResult.missingOfferToken:
        _showError(
          context,
          'Google Play subscription offer was not found. In the admin portal set '
          'Google product ID to edu_mon (subscription id) and base plan id to '
          'edumon-001, and confirm the subscription is Active in Play Console.',
        );
        break;
      case PurchaseStartResult.productNotFound:
        _showError(
          context,
          'Subscription product not found in the store. Please try again later.',
        );
        break;
      case PurchaseStartResult.requestFailed:
        _showError(context, 'Could not start purchase. Please try again.');
        break;
      case PurchaseStartResult.unsupported:
        _showError(
            context, 'In-app purchases are not supported on this platform.');
        break;
    }
    _pageCtrl.pendingPlan.value = null;
    return false;
  }

  Future<void> _onRestorePurchases(BuildContext context) async {
    if (_orgB2bMode) return;
    _pageCtrl.isProcessing.value = true;
    try {
      await _store.restorePurchases();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            'Restore requested. If you have an active subscription it will activate shortly.',
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          backgroundColor: AppColors.deepTeal,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    } catch (e) {
      log('_onRestorePurchases error: $e');
      if (context.mounted) {
        _showError(context, 'Could not restore purchases. Please try again.');
      }
    } finally {
      _pageCtrl.isProcessing.value = false;
    }
  }

  void _showError(BuildContext context, String msg) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
      backgroundColor: AppColors.red600,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final pageCtrl = _pageCtrl;

    return Scaffold(
      backgroundColor: SubscriptionTheme.scaffoldBackground(context),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: screenHeight * 0.75,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: SubscriptionTheme.heroGradient(context),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildSlimHeader(context),
                Expanded(
                  child: Obx(() {
                    if (_isApprovalPending()) {
                      return const _ApprovalOnlyBody();
                    }
                    if (_ctrl.isLoading.value) {
                      // The pager is torn down while loading, so allow the
                      // default page to be re-applied once data is back.
                      _didInitDefaultPage = false;
                      return const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.primaryColor),
                      );
                    }
                    if (_ctrl.errorMessage.value.isNotEmpty) {
                      return _buildError(context);
                    }
                    if (_ctrl.plans.isEmpty) {
                      return Center(
                        child: Text('No plans available',
                            style: GoogleFonts.poppins(
                                color:
                                    SubscriptionTheme.secondaryText(context))),
                      );
                    }
                    // Default to the user's current plan (if any) instead of
                    // always opening on the first plan.
                    final subscriptionObj = _ctrl.currentSubscription
                        .value?['subscription'] as Map<String, dynamic>?;
                    final activePlanId =
                        subscriptionObj?['plan']?['id'] as int?;
                    _maybeSelectDefaultPage(_ctrl.plans, activePlanId);
                    return _buildPager(context, pageCtrl);
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _isApprovalPending() {
    if (!Get.isRegistered<ProApprovalController>()) return false;
    return ProApprovalController.to.isPending.value;
  }

  // ── Slim header (minimized app bar) ─────────────────────────────────────

  Widget _buildSlimHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: [
          _BackButton(
            onTap: () {
              if (GoRouter.of(context).canPop()) {
                context.pop();
              } else {
                context.go(Routes.yogaHome);
              }
            },
          ),
          Expanded(
            child: Center(
              child: Obx(() => Text(
                    _isApprovalPending() ? 'Restore Access' : 'Plans & Pricing',
                    style: GoogleFonts.poppins(
                      color: SubscriptionTheme.headerOnGradient(context),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  )),
            ),
          ),
          Obx(() {
            if (_ctrl.isLoading.value) {
              return SizedBox(
                width: 36,
                height: 36,
                child: Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: SubscriptionTheme.headerOnGradient(context),
                      strokeWidth: 2,
                    ),
                  ),
                ),
              );
            }
            return GestureDetector(
              onTap: () => _ctrl.loadPlans(),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: SubscriptionTheme.headerButtonFill(context),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.refresh_rounded,
                    color: SubscriptionTheme.headerOnGradient(context),
                    size: 19),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── Swipeable plan pager ────────────────────────────────────────────────

  Widget _buildPager(
      BuildContext context, _SubscriptionPlanPageController pageCtrl) {
    final plans = _ctrl.plans;
    return Column(
      children: [
        Expanded(
          child: Obx(() {
            final subscriptionObj = _ctrl.currentSubscription
                .value?['subscription'] as Map<String, dynamic>?;
            final activePlanId = subscriptionObj?['plan']?['id'] as int?;
            final rawEndDate = subscriptionObj?['end_date'] as String?;
            final rawEndTime = subscriptionObj?['start_time'] as String?;
            final rawExpiresUtc = subscriptionObj?['expires_at_utc'] as String?;

            // A plan only counts as "active" (and locks the others) while
            // its end date/time hasn't passed yet.
            final hasActivePlan = activePlanId != null &&
                !_isPlanExpired(
                  rawEndDate,
                  rawEndTime,
                  DateTime.now(),
                  expiresAtUtc: rawExpiresUtc,
                );

            SubscriptionPlanModel? activePlan;
            if (hasActivePlan) {
              activePlan = plans.firstWhereOrNull((p) => p.id == activePlanId);
            }
            final isActivePlanFree = activePlan?.isFree ?? false;
            final processing = pageCtrl.isProcessing.value;
            final selectedId = _ctrl.selectedPlan.value?.id;

            // Read store prices ONCE here (inside the existing Obx) instead
            // of wrapping every card in its own Obx. The service is only
            // looked up, never created, while building.
            final store = Get.isRegistered<StorePurchaseService>()
                ? Get.find<StorePurchaseService>()
                : null;
            final hasStorePrices =
                store != null && store.storePricesByProductId.isNotEmpty;

            return PageView.builder(
              controller: pageCtrl.pageController,
              itemCount: plans.length,
              onPageChanged: (index) {
                pageCtrl.currentPage.value = index;
                _ctrl.selectPlan(plans[index]);
              },
              itemBuilder: (context, index) {
                final plan = plans[index];
                final isActivePlan = hasActivePlan && plan.id == activePlanId;
                final isSelected = selectedId == plan.id;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
                  child: _PlanShowcaseCard(
                    plan: plan,
                    allPlans: plans,
                    isActivePlan: isActivePlan,
                    isSelected: isSelected,
                    storePriceLabel:
                        hasStorePrices ? store.priceLabelForPlan(plan) : null,
                    // If the active plan is free, every plan can be
                    // upgraded to; otherwise only the active plan is
                    // enabled.
                    isEnabled: hasActivePlan
                        ? (isActivePlanFree ? true : isActivePlan)
                        : true,
                    isProcessing: processing,
                    endDate: isActivePlan ? rawEndDate : null,
                    endTime: isActivePlan ? rawEndTime : null,
                    expiresAtUtc: isActivePlan ? rawExpiresUtc : null,
                    onGetPlan: () => _onContinue(context, plan),
                  ),
                );
              },
            );
          }),
        ),
        const SizedBox(height: 10),
        Obx(() => _PageIndicator(
              count: plans.length,
              activeIndex: pageCtrl.currentPage.value,
            )),
        const SizedBox(height: 8),
        Text(
          'Swipe to see more plans  •  Secure payment via App Store / Google Play',
          style: GoogleFonts.poppins(
            fontSize: 11,
            color: SubscriptionTheme.secondaryText(context),
          ),
        ),
        if (!_orgB2bMode && (Platform.isAndroid || Platform.isIOS))
          Obx(() {
            final busy = pageCtrl.isProcessing.value;
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: TextButton(
                onPressed: busy ? null : () => _onRestorePurchases(context),
                child: Text(
                  'Restore purchases',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryColor,
                  ),
                ),
              ),
            );
          }),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildError(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline_rounded,
              size: 40, color: SubscriptionTheme.secondaryText(context)),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              _ctrl.errorMessage.value,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                  color: SubscriptionTheme.secondaryText(context),
                  fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _ctrl.loadPlans,
            child: Text('Retry',
                style: GoogleFonts.poppins(color: AppColors.primaryColor)),
          ),
        ],
      ),
    );
  }
}

// ── Back button ───────────────────────────────────────────────────────────────

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: SubscriptionTheme.headerButtonFill(context),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.arrow_back_rounded,
            color: SubscriptionTheme.headerOnGradient(context), size: 19),
      ),
    );
  }
}

// ── Page indicator dots ───────────────────────────────────────────────────────

class _PageIndicator extends StatelessWidget {
  final int count;
  final int activeIndex;
  const _PageIndicator({required this.count, required this.activeIndex});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final active = i == activeIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: active ? 20 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: active
                ? AppColors.primaryColor
                : SubscriptionTheme.inactiveIndicator(context),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

// ── Plan showcase card ────────────────────────────────────────────────────────
// The active plan's card runs its own 1-second ticker so the "time left" text
// stays accurate without depending on any external polling controller.

class _PlanShowcaseCard extends StatefulWidget {
  final SubscriptionPlanModel plan;
  final List<SubscriptionPlanModel> allPlans;
  final bool isActivePlan;
  final bool isSelected;
  final bool isEnabled;
  final bool isProcessing;
  final String? storePriceLabel;
  final String? endDate;
  final String? endTime;
  final String? expiresAtUtc;
  final VoidCallback onGetPlan;

  const _PlanShowcaseCard({
    required this.plan,
    required this.allPlans,
    required this.isActivePlan,
    required this.isSelected,
    required this.isEnabled,
    required this.isProcessing,
    required this.onGetPlan,
    this.storePriceLabel,
    this.endDate,
    this.endTime,
    this.expiresAtUtc,
  });

  @override
  State<_PlanShowcaseCard> createState() => _PlanShowcaseCardState();
}

class _PlanShowcaseCardState extends State<_PlanShowcaseCard> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _restartTicker();
  }

  @override
  void didUpdateWidget(covariant _PlanShowcaseCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActivePlan != widget.isActivePlan ||
        oldWidget.endDate != widget.endDate ||
        oldWidget.endTime != widget.endTime ||
        oldWidget.expiresAtUtc != widget.expiresAtUtc) {
      _restartTicker();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  bool get _isPro => !widget.plan.isFree;

  DateTime? get _endDateTime => _planEndDateTime(
        widget.endDate,
        widget.endTime,
        expiresAtUtc: widget.expiresAtUtc,
      );

  void _restartTicker() {
    _ticker?.cancel();
    _ticker = null;
    if (widget.isActivePlan && _endDateTime != null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    }
  }

  // Heuristic "Most Popular" flag: the paid yearly plan.
  bool get _isPopular => _isPro && widget.plan.billingCycle == 'yearly';

  /// Computes an on-card discount badge by comparing this plan's price to
  /// the equivalent cost of the monthly plan over the same period. Purely
  /// cosmetic — does not affect what's actually charged.
  ({double original, int percentOff})? _discountInfo() {
    final plan = widget.plan;
    if (plan.billingCycle != 'yearly') return null;
    final yearlyAmount = _parseAmount(plan.priceLabel);
    if (yearlyAmount == null) return null;
    SubscriptionPlanModel? monthly;
    for (final p in widget.allPlans) {
      if (p.billingCycle == 'monthly' && !p.isFree) {
        monthly = p;
        break;
      }
    }
    if (monthly == null) return null;
    final monthlyAmount = _parseAmount(monthly.priceLabel);
    if (monthlyAmount == null) return null;
    final originalYearly = monthlyAmount * 12;
    if (originalYearly <= yearlyAmount) return null;
    final percentOff =
        (((originalYearly - yearlyAmount) / originalYearly) * 100).round();
    return (original: originalYearly, percentOff: percentOff);
  }

  String _billingCycleLabel() {
    switch (widget.plan.billingCycle) {
      case 'monthly':
        return 'Month';
      case 'yearly':
        return 'Year';
      case 'lifetime':
        return 'Lifetime';
      default:
        return '';
    }
  }

  String _subtitle() {
    final plan = widget.plan;
    if (plan.isFree) return 'Great way to get started';
    if (plan.billingCycle == 'yearly') return 'Best value for committed users';
    return 'Full access, billed month to month';
  }

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];

  /// "24 Jul 2026"
  String? _formattedEndDate() {
    final end = _endDateTime;
    if (end == null) return null;
    return '${end.day} ${_months[end.month - 1]} ${end.year}';
  }

  String? _formattedEndTime() {
    final end = _endDateTime;
    if (end == null) return null;
    final hour = end.hour % 12 == 0 ? 12 : end.hour % 12;
    final meridiem = end.hour >= 12 ? 'PM' : 'AM';
    final minute = end.minute.toString().padLeft(2, '0');
    final second = end.second.toString().padLeft(2, '0');
    return '${hour.toString().padLeft(2, '0')}:$minute:$second $meridiem';
  }

  static String _keyForLabel(String label) {
    const reverse = <String, String>{
      'Yoga Routines': 'yoga',
      'Fitness Games': 'games',
      'All Premium Routines': 'premium_routines',
      'AI Pose Camera': 'ai_analysis',
      'Meditation & Breathing': 'meditation',
      'Full Step History': 'step_history',
      'Complete Activity History': 'full_activity',
      'Leaderboard Access': 'leaderboard',
      'Custom Routines Builder': 'custom_routines',
    };
    return reverse[label] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final isActivePlan = widget.isActivePlan;
    final isSelected = widget.isSelected;
    final isEnabled = widget.isEnabled;
    final isProcessing = widget.isProcessing;

    final accent = _isPro ? AppColors.goldyellow : AppColors.primaryColor;
    final discount = _discountInfo();

    // Prefer the real store price for paid plans when available.
    final priceSource = (widget.storePriceLabel != null &&
            widget.storePriceLabel!.isNotEmpty &&
            !plan.isFree)
        ? widget.storePriceLabel!
        : _toRupeeLabel(plan.priceLabel);
    final parts = priceSource.contains('/')
        ? priceSource.split('/')
        : [priceSource, _billingCycleLabel()];

    final timeLeftLabel = isActivePlan
        ? _formatTimeLeft(widget.endDate, widget.endTime, _now,
            expiresAtUtc: widget.expiresAtUtc)
        : null;
    final expiringSoon = isActivePlan &&
        _isExpiringSoon(widget.endDate, widget.endTime, _now,
            expiresAtUtc: widget.expiresAtUtc);

    final card = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: SubscriptionTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isSelected
              ? AppColors.transparent
              : SubscriptionTheme.border(context),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: SubscriptionTheme.cardShadow(context),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Discount pill, centered ─────────────────────────────
            if (discount != null)
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: SubscriptionTheme.cardSurface(context),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppColors.primaryColor.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    'SAVE ${discount.percentOff}% OFF',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryColor,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            if (discount != null) const SizedBox(height: 16),

            // ── Icon + status pill row ───────────────────────────────
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: accent.withValues(alpha: 0.4), width: 1.4),
                  ),
                  child: Icon(Icons.bolt_rounded, color: accent, size: 22),
                ),
                const Spacer(),
                if (isActivePlan)
                  _StatusPill(label: 'Your Plan', color: accent, filled: true)
                else if (_isPopular)
                  const _StatusPill(
                      label: 'Most Popular',
                      color: AppColors.primaryColor,
                      filled: true),
              ],
            ),
            const SizedBox(height: 22),

            // ── Name + subtitle ───────────────────────────────────────
            Text(
              plan.name,
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: SubscriptionTheme.primaryText(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _subtitle(),
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: SubscriptionTheme.secondaryText(context),
              ),
            ),
            const SizedBox(height: 22),

            // ── Price ──────────────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    parts[0],
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      color: SubscriptionTheme.primaryText(context),
                      height: 1,
                    ),
                  ),
                ),
                if (parts.length > 1 && parts[1].isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5, left: 3),
                    child: Text(
                      '/${parts[1]}',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: SubscriptionTheme.secondaryText(context),
                      ),
                    ),
                  ),
              ],
            ),
            if (discount != null) ...[
              const SizedBox(height: 4),
              Text(
                _toRupeeLabel(discount.original.toStringAsFixed(0)),
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  color: AppColors.grey.withValues(alpha: 0.7),
                  decoration: TextDecoration.lineThrough,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 22),

            // ── CTA button ────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: (isEnabled && !isActivePlan && !isProcessing)
                    ? widget.onGetPlan
                    : null,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: !isEnabled
                        ? AppColors.grey.withValues(alpha: 0.4)
                        : (isActivePlan ? accent : AppColors.primaryColor),
                    width: 1.4,
                  ),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25)),
                ),
                child: isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: AppColors.primaryColor, strokeWidth: 2.2),
                      )
                    : Text(
                        isActivePlan
                            ? 'Current Plan'
                            : plan.isFree
                                ? 'Continue with Free'
                                : 'Get Plan',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: !isEnabled
                              ? SubscriptionTheme.secondaryText(context)
                              : (isActivePlan
                                  ? accent
                                  : AppColors.primaryColor),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 22),

            // ── Divider ───────────────────────────────────────────────
            Row(
              children: [
                Icon(Icons.diamond,
                    size: 6,
                    color: AppColors.primaryColor.withValues(alpha: 0.6)),
                Expanded(
                  child: Container(
                    height: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    color: SubscriptionTheme.divider(context),
                  ),
                ),
                Icon(Icons.diamond,
                    size: 6,
                    color: AppColors.primaryColor.withValues(alpha: 0.6)),
              ],
            ),
            const SizedBox(height: 18),

            Text(
              'Exclusive Program Benefits',
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: SubscriptionTheme.primaryText(context),
              ),
            ),
            const SizedBox(height: 12),

            // ── Feature list (scrolls if it overflows the card) ───────
            if (plan.featureList.isNotEmpty)
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: plan.featureList
                        .map((label) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _BenefitRow(
                                label: label,
                                icon: _kFeatureIcons[_keyForLabel(label)] ??
                                    Icons.check_circle_outline_rounded,
                                color: accent,
                              ),
                            ))
                        .toList(),
                  ),
                ),
              )
            else
              const Spacer(),

            // ── Bottom split row: End Date (left) · Time Left (right) ──
            // Only the user's active plan has a real end date.
            if (isActivePlan && _formattedEndDate() != null) ...[
              const SizedBox(height: 14),
              Container(height: 1, color: SubscriptionTheme.divider(context)),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _CardBottomStat(
                      icon: Icons.event_rounded,
                      label: 'Plan Ends',
                      value: _formattedEndDate()!,
                      subValue: _formattedEndTime(),
                      color: accent,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 38,
                    margin: const EdgeInsets.symmetric(horizontal: 14),
                    color: SubscriptionTheme.divider(context),
                  ),
                  Expanded(
                    child: _CardBottomStat(
                      icon: expiringSoon
                          ? Icons.timer_outlined
                          : Icons.hourglass_bottom_rounded,
                      label: 'Time Left',
                      value: timeLeftLabel ?? '—',
                      alignEnd: true,
                      color: expiringSoon ? AppColors.red600 : accent,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );

    // The card being viewed / currently chosen gets an animated "running"
    // border so the selection state is obvious even mid-swipe.
    return isSelected ? _RunningBorder(color: accent, child: card) : card;
  }
}

/// One half of the bottom "End Date | Time Left" split row.
class _CardBottomStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? subValue;
  final bool alignEnd;
  final Color color;

  const _CardBottomStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.subValue,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    final crossAlign =
        alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    return Column(
      crossAxisAlignment: crossAlign,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: alignEnd ? TextDirection.rtl : TextDirection.ltr,
          children: [
            Icon(icon,
                size: 13, color: SubscriptionTheme.secondaryText(context)),
            const SizedBox(width: 5),
            Text(
              label,
              style: GoogleFonts.poppins(
                color: SubscriptionTheme.secondaryText(context),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          value,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: GoogleFonts.poppins(
            color: color,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (subValue != null && subValue!.isNotEmpty) ...[
          const SizedBox(height: 1),
          Text(
            subValue!,
            style: GoogleFonts.poppins(
              color: SubscriptionTheme.secondaryText(context),
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

/// Animated "marching" border used to make the currently selected plan card
/// obvious. A soft gradient arc continuously rotates around the card edge.
class _RunningBorder extends StatefulWidget {
  final Widget child;
  final Color color;
  final double borderRadius;

  const _RunningBorder({
    required this.child,
    required this.color,
    this.borderRadius = 28,
  });

  @override
  State<_RunningBorder> createState() => _RunningBorderState();
}

class _RunningBorderState extends State<_RunningBorder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        return CustomPaint(
          foregroundPainter: _RunningBorderPainter(
            progress: _controller.value,
            color: widget.color,
            radius: widget.borderRadius,
          ),
          child: child,
        );
      },
    );
  }
}

class _RunningBorderPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double radius;

  _RunningBorderPainter(
      {required this.progress, required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(1, 1, size.width - 2, size.height - 2);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..shader = SweepGradient(
        colors: [
          color.withValues(alpha: 0.0),
          color.withValues(alpha: 0.85),
          color,
          color.withValues(alpha: 0.85),
          color.withValues(alpha: 0.0),
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.12, 0.22, 0.32, 0.45, 1.0],
        transform: GradientRotation(progress * 6.28319),
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _RunningBorderPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final bool filled;
  const _StatusPill(
      {required this.label, required this.color, this.filled = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: filled ? color : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: filled ? null : Border.all(color: color),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: filled ? Colors.white : color,
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const _BenefitRow(
      {required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    // Bold the first word to echo the reference design's emphasis style.
    final words = label.trim().split(' ');
    final firstWord = words.isNotEmpty ? words.first : '';
    final rest = words.length > 1 ? ' ${words.sublist(1).join(' ')}' : '';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: SubscriptionTheme.bodyText(context),
              ),
              children: [
                TextSpan(
                    text: firstWord,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(
                    text: rest,
                    style: const TextStyle(fontWeight: FontWeight.w400)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Approval-only body ────────────────────────────────────────────────────────

class _ApprovalOnlyBody extends StatelessWidget {
  const _ApprovalOnlyBody();

  @override
  Widget build(BuildContext context) {
    final controller = ProApprovalController.to;
    return Obx(() {
      final loading = controller.isSubmitting.value;
      final onHold = controller.isOnHold;
      final holdNote = controller.holdNote.value.trim();
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
              decoration: BoxDecoration(
                color: SubscriptionTheme.cardSurface(context),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: SubscriptionTheme.border(context)),
                boxShadow: [
                  BoxShadow(
                    color: SubscriptionTheme.cardShadow(context),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primaryColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.verified_user_rounded,
                        color: AppColors.primaryColor, size: 32),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    onHold ? 'Approval pending' : 'Welcome back!',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: SubscriptionTheme.primaryText(context),
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    onHold
                        ? 'Your Pro access is on hold. You can use Pro again '
                            'after the admin releases your subscription.'
                        : 'Your previous Pro plan is still on file for this '
                            'email. You don\'t need to subscribe again — just '
                            'send an approval request to restore access.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: SubscriptionTheme.secondaryText(context),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            if (holdNote.isNotEmpty) ...[
              _ApprovalHoldNoteCard(note: holdNote),
              const SizedBox(height: 18),
            ],
            _BulletRow(
              icon:
                  onHold ? Icons.hourglass_top_rounded : Icons.flash_on_rounded,
              title: onHold ? 'Waiting for admin' : 'Instant restore',
              subtitle: onHold
                  ? 'Pro remains locked until the admin releases your access.'
                  : 'Approval is granted as soon as you tap the button.',
            ),
            const SizedBox(height: 12),
            const _BulletRow(
              icon: Icons.payments_outlined,
              title: 'No new payment',
              subtitle: 'We re-use your existing subscription on file.',
            ),
            const SizedBox(height: 12),
            const _BulletRow(
              icon: Icons.history_rounded,
              title: 'Same Pro features',
              subtitle: 'Yoga, premium routines, AI camera, meditation & more.',
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: loading || onHold
                    ? null
                    : () => controller.submitApproval(context),
                icon: loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Icon(
                        onHold
                            ? Icons.hourglass_top_rounded
                            : Icons.lock_open_rounded,
                        size: 20,
                      ),
                label: Text(
                  loading
                      ? 'Requesting approval…'
                      : onHold
                          ? 'Waiting for Admin Release'
                          : 'Ask for Approval',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    letterSpacing: 0.2,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () {
                if (GoRouter.of(context).canPop()) {
                  context.pop();
                } else {
                  context.go(Routes.yogaHome);
                }
              },
              child: Text(
                'Maybe later',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: SubscriptionTheme.secondaryText(context),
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

class _ApprovalHoldNoteCard extends StatelessWidget {
  final String note;
  const _ApprovalHoldNoteCard({required this.note});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.goldyellow.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.goldyellow.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded,
              color: _darken(AppColors.goldyellow, 0.18), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Admin comment',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: _darken(AppColors.goldyellow, 0.22),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  note,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    height: 1.45,
                    color: _darken(AppColors.goldyellow, 0.22),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _BulletRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: SubscriptionTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SubscriptionTheme.border(context), width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primaryColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: SubscriptionTheme.primaryText(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    color: SubscriptionTheme.secondaryText(context),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}