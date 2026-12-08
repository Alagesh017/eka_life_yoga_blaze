// ignore_for_file: use_build_context_synchronously, deprecated_member_use, library_private_types_in_public_api

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import '../../../app/common/utils/app_bottom_sheet.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/org/org_membership_prefs.dart';
import '../../../app/navigation/routes/routes.dart';
import '../../../features/subscription/controller/subscription_controller.dart';
import '../../../styles/themes/app_colors.dart';
import '../../../widgets/pro_gate.dart';
import '../../../widgets/custom_appbar.dart';
import '../controller/routines_controller.dart';
import '../widgets/my_routine_card.dart';
import '../helpers/custom_routine_theme.dart';
import 'create_routine_page.dart';
import '../../../widgets/common_widgets/exit_confirmation_dialog.dart';

class _MyRoutinesPageController extends GetxController {
  var bootstrapped = false;
}

class MyRoutinesPage extends StatelessWidget {
  MyRoutinesPage({super.key});

  final RoutinesController _controller = Get.isRegistered<RoutinesController>()
      ? Get.find<RoutinesController>()
      : Get.put(RoutinesController());

  _MyRoutinesPageController get _pageCtrl =>
      Get.isRegistered<_MyRoutinesPageController>()
          ? Get.find<_MyRoutinesPageController>()
          : Get.put(_MyRoutinesPageController());

  final List<LinearGradient> _avatarGradients = const [
    LinearGradient(colors: [AppColors.orange, AppColors.deepOrange]),
    LinearGradient(colors: [AppColors.deepOrange, AppColors.orange]),
    LinearGradient(colors: [AppColors.orange, AppColors.amberAccent]),
    LinearGradient(colors: [AppColors.deepOrange, AppColors.amberAccent]),
    LinearGradient(colors: [AppColors.amberAccent, AppColors.orange]),
  ];

  bool _orgProgramBlocksCreate() =>
      OrgMembershipPrefs.isOrgMember &&
      !OrgMembershipPrefs.isOrgStaff &&
      OrgMembershipPrefs.lockMemberProgram;

  void _ensureBootstrap(BuildContext context) {
    if (_pageCtrl.bootstrapped) return;

    _pageCtrl.bootstrapped = true;

    final uri = GoRouterState.of(context).uri;

    final token = uri.queryParameters['reload'];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.checkReloadToken(token);

      _controller.getUserIdAndFetchRoutines(forceRefresh: true);
    });
  }

  Future<void> _confirmDeleteRoutine(
      BuildContext context, int routineId) async {
    final result = await showAppModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.transparent,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;

        return BottomSheetSafeBody(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Material(
              color: cs.surface,
              elevation: 2,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        size: 38, color: AppColors.red),
                    const SizedBox(height: 8),
                    Text(
                      'Delete routine?',
                      style: GoogleFonts.lato(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'This action cannot be undone.',
                      style: GoogleFonts.lato(
                        fontSize: 13.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.red600,
                            ),
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: const Text('Delete'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (result == true) {
      await _controller.deleteRoutine(routineId);
    }
  }

  @override
  Widget build(BuildContext context) {
    _ensureBootstrap(context);

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;

        final currentRoute = GoRouterState.of(context).uri.toString();

        if (currentRoute == Routes.yogaHome) {
          final shouldExit = await showExitConfirmationDialog(context);

          if (shouldExit == true) {
            SystemNavigator.pop();
          }
        } else {
          if (context.canPop()) {
            context.pop();
          }
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: const CustomAppBar(
          imagePath: 'assets/app_logo.png',
          showMenu: true,
          showHomeButton: false,
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            Obx(() => _controller.isLoading.value
                ? _buildLoadingShimmer(context)
                : _controller.routines.isEmpty
                    ? _buildEmptyState(
                        context,
                        title: 'No Routines Yet',
                        message:
                            'Tap "Create routine" to build your first plan.',
                        primary: 'Create routine',
                        onPrimary: () {
                          if (_orgProgramBlocksCreate()) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Your organisation manages routines. Ask your admin to enable self-service.',
                                ),
                              ),
                            );

                            return;
                          }

                          if (!SubscriptionController.hasFeature(
                              'custom_routines')) {
                            ProUpgradeSheet.show(context, 'custom_routines');

                            return;
                          }

                          Globals.sharedPreferences.remove("data");

                          Globals.sharedPreferences.remove("isEdit");

                          Get.to(() => CreateRoutinePage());
                        },
                      )
                    : _buildRoutineList(context)),
            if (!SubscriptionController.hasFeature('custom_routines'))
              Positioned(
                bottom: 90,
                left: 16,
                right: 16,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.primaryColor,
                        AppColors.teal700,
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryColor.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.workspace_premium_rounded,
                          color: AppColors.white, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Upgrade to Pro to create custom routines',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () =>
                            ProUpgradeSheet.show(context, 'custom_routines'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: AppColors.white.withValues(alpha: 0.4)),
                          ),
                          child: Text(
                            'Upgrade',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Fixed header card

            Positioned(
              top: kToolbarHeight + MediaQuery.of(context).padding.top + 8,
              left: 20,
              right: 20,
              child: Obx(() => _controller.routines.isNotEmpty
                  ? Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.teal700, AppColors.teal600],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.teal700.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.white.withValues(alpha: 0.3),
                                  width: 1,
                                ),
                              ),
                              child: const Icon(
                                Icons.fitness_center_rounded,
                                color: AppColors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'My Routines',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.white,
                                      height: 1.2,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_controller.routines.length} ${_controller.routines.length == 1 ? 'routine' : 'routines'} available',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.white
                                          .withValues(alpha: 0.9),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink()),
            ),
          ],
        ),
        floatingActionButton: _orgProgramBlocksCreate()
            ? null
            : Obx(() {
                final hasRoutines = _controller.routines.isNotEmpty;
                final isLocked =
                    !SubscriptionController.hasFeature('custom_routines');

                return Padding(
                  // Increase this value to move the FAB farther above the bottom.
                  padding: const EdgeInsets.only(bottom: 80),
                  child: AnimatedScale(
                    scale: hasRoutines ? 1.0 : 0.85,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isLocked
                              ? [AppColors.grey400, AppColors.grey600]
                              : [AppColors.orange, AppColors.deepOrange],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: (isLocked
                                    ? AppColors.grey400
                                    : AppColors.orange)
                                .withValues(alpha: 0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: FloatingActionButton.extended(
                        heroTag: 'addRoutineFab',
                        onPressed: () {
                          if (isLocked) {
                            ProUpgradeSheet.show(context, 'custom_routines');
                            return;
                          }
                          Globals.sharedPreferences.remove('data');
                          Globals.sharedPreferences.remove('isEdit');
                          Get.to(() => CreateRoutinePage());
                        },
                        elevation: 0,
                        backgroundColor: AppColors.transparent,
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        icon: const Icon(
                          Icons.add_rounded,
                          color: AppColors.white,
                          size: 22,
                        ),
                        label: Text(
                          'Create',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
      ),
    );
  }

  Widget _buildRoutineList(BuildContext context) {
    final media = MediaQuery.of(context);

    return RefreshIndicator(
      color: AppColors.teal800,
      displacement: 50,
      strokeWidth: 3,
      backgroundColor: CustomRoutineTheme.cardSurface(context),
      onRefresh: _controller.refreshRoutines,
      child: Obx(() => CustomScrollView(
            physics: _controller.isRefreshing.value
                ? const AlwaysScrollableScrollPhysics()
                : const BouncingScrollPhysics(),
            slivers: [
              // Spacer for fixed header

              SliverToBoxAdapter(
                child: SizedBox(
                  height: kToolbarHeight + media.padding.top + 96,
                ),
              ),

              // Routine cards with fade effects

              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final routine = _controller.routines[index];

                      final animation =
                          Tween<double>(begin: 0.0, end: 1.0).animate(
                        CurvedAnimation(
                          parent: _controller.animationController,
                          curve: Interval(
                            (1 / _controller.routines.length) * index,
                            1.0,
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                      );

                      // Check if this routine is currently selected

                      final selectedRoutineId = Globals.sharedPreferences
                              .getInt('selected_routine') ??
                          Globals.sharedPreferences
                              .getInt('selected_routine_id');

                      final routineId = routine['routine_yoga_id'] ??
                          routine['routine_id'] ??
                          routine['id'];

                      final isSelected = routineId == selectedRoutineId;

                      // Add fade effect at top with staggered animation

                      Widget cardWidget = TweenAnimationBuilder<double>(
                        key: ValueKey('routine-${routine['id']}-$index'),
                        duration: Duration(milliseconds: 350 + (index * 60)),
                        curve: Curves.easeOutCubic,
                        tween: Tween(begin: 0.0, end: 1.0),
                        builder: (context, animValue, _) {
                          return Transform.translate(
                            offset: Offset(0, 15 * (1 - animValue)),
                            child: Opacity(
                              opacity: animValue,
                              child: Padding(
                                padding: EdgeInsets.only(
                                  bottom: 16,
                                  top: index == 0 ? 12 : 0,
                                ),
                                child: MyRoutineCard(
                                  routine: routine,
                                  animation: animation,
                                  gradient: _avatarGradients[
                                      index % _avatarGradients.length],
                                  serialNumber: index + 1,
                                  isAlternate: index % 2 == 1,
                                  isSelected: isSelected,
                                  onDelete: () {
                                    final rid = (routine['routine_yoga_id'] ??
                                        routine['routine_id'] ??
                                        routine['id']);

                                    final intId = rid is int
                                        ? rid
                                        : int.tryParse('$rid') ?? -1;

                                    if (intId > 0) {
                                      _confirmDeleteRoutine(context, intId);
                                    }
                                  },
                                  onOpen: null,
                                  onEdit: () async {
                                    await Globals.sharedPreferences
                                        .setBool("isEdit", true);

                                    await Globals.sharedPreferences.setString(
                                        "data", json.encode(routine));

                                    await Get.to(() => CreateRoutinePage());
                                  },
                                ),
                              ),
                            ),
                          );
                        },
                      );

                      // Add top fade for first item

                      if (index == 0) {
                        cardWidget = Stack(
                          children: [
                            cardWidget,
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: 20,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      CustomRoutineTheme.pageBackground(
                                          context),
                                      CustomRoutineTheme.pageBackground(context)
                                          .withValues(alpha: 0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      }

                      // Add divider between cards (except last)

                      if (index < _controller.routines.length - 1) {
                        return Column(
                          children: [
                            cardWidget,
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              child: Container(
                                height: 1,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.transparent,
                                      AppColors.teal200.withValues(alpha: 0.3),
                                      AppColors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        );
                      }

                      return cardWidget;
                    },
                    childCount: _controller.routines.length,
                  ),
                ),
              ),

              // Bottom fade effect

              SliverToBoxAdapter(
                child: Container(
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: CustomRoutineTheme.bottomFadeGradient(context),
                    ),
                  ),
                ),
              ),
            ],
          )),
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required String title,
    required String message,
    String? primary,
    VoidCallback? onPrimary,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Material(
          elevation: 0,
          color: CustomRoutineTheme.cardSurface(context),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: CustomRoutineTheme.isDark(context)
                    ? CustomRoutineTheme.border(context)
                    : AppColors.teal100.withValues(alpha: 0.5),
                width: 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          AppColors.teal700.withValues(alpha: 0.1),
                          AppColors.teal600.withValues(alpha: 0.05),
                        ],
                      ),
                    ),
                    child: const Icon(
                      Icons.spa_rounded,
                      size: 64,
                      color: AppColors.teal700,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: CustomRoutineTheme.headingText(context),
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: CustomRoutineTheme.mutedText(context),
                      height: 1.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  if (primary != null && onPrimary != null) ...[
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: onPrimary,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryButtonColor,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                      ),
                      icon: const Icon(Icons.add_circle_outline, size: 20),
                      label: Text(
                        primary,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Builds shimmer skeleton for loading state with staggered animations

  Widget _buildLoadingShimmer(BuildContext context) {
    final media = MediaQuery.of(context);

    return Stack(
      children: [
        // Header shimmer with fade-in animation

        Positioned(
          top: kToolbarHeight + media.padding.top + 8,
          left: 20,
          right: 20,
          child: TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (context, animValue, child) {
              return Transform.translate(
                offset: Offset(0, -10 * (1 - animValue)),
                child: Opacity(
                  opacity: animValue,
                  child: child,
                ),
              );
            },
            child: Shimmer.fromColors(
              baseColor: CustomRoutineTheme.shimmerBase(context),
              highlightColor: CustomRoutineTheme.shimmerHighlight(context),
              period: const Duration(milliseconds: 1400),
              child: Container(
                height: 80,
                decoration: BoxDecoration(
                  color: CustomRoutineTheme.cardSurface(context),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: CustomRoutineTheme.cardShadow(context),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Routine cards shimmer with staggered fade-in

        Positioned.fill(
          top: kToolbarHeight + media.padding.top + 108,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
            itemCount: 5,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (_, index) {
              return TweenAnimationBuilder<double>(
                key: ValueKey('shimmer-card-$index'),
                duration: Duration(milliseconds: 450 + (index * 80)),
                curve: Curves.easeOutCubic,
                tween: Tween(begin: 0.0, end: 1.0),
                builder: (context, animValue, child) {
                  return Transform.translate(
                    offset: Offset(0, 20 * (1 - animValue)),
                    child: Opacity(
                      opacity: animValue * 0.9,
                      child: child,
                    ),
                  );
                },
                child: Shimmer.fromColors(
                  baseColor: CustomRoutineTheme.shimmerBase(context),
                  highlightColor: CustomRoutineTheme.shimmerHighlight(context),
                  period: Duration(milliseconds: 1400 + (index * 100)),
                  child: Container(
                    height: 140,
                    decoration: BoxDecoration(
                      color: CustomRoutineTheme.cardSurface(context),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: CustomRoutineTheme.cardShadow(context),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
