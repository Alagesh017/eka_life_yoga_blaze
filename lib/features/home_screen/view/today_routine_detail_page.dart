// ignore_for_file: library_private_types_in_public_api

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import '../../subscription/subscription_navigation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/config/product_ui_config.dart';
import '../../../app/core/auth/session_auth_gate.dart';
import '../../../app/common/utils/timezone_utils.dart';
import '../../../styles/themes/app_colors.dart';
import 'helpers/home_activity_navigation.dart';
import 'helpers/home_screen_theme.dart';
import '../../../widgets/drawer/view/drawer_view.dart';
import '../widgets/routine/routine_detail/routine_yoga_detail_app_bar.dart';
import '../widgets/routine/routine_detail/today_routine_insights_section.dart';
import '../widgets/routine/routine_detail/yoga_pose_card.dart';
import '../widgets/routine/routine_detail/today_session_hero_card.dart';
import '../widgets/routine/routine_detail/today_yoga_hub_search.dart';
import '../widgets/routine/routine_detail/yoga_pose_grid_layout.dart';
import '../widgets/routine/routine_detail/yoga_pose_grid_shimmer.dart';
import '../widgets/dashboard/yoga_section_states.dart';
import 'yoga_detail_page.dart';
import '../controller/home_controller.dart';
import '../service/routine_service.dart';
import '../service/routine_day_query.dart';
import '../../yoga/camera_view/services/routine_progress_service.dart';
import '../../../app/core/config/env_config.dart';
import '../../../app/core/config/yoga_test_mode.dart';
import '../../subscription/controller/subscription_controller.dart';
import '../../subscription/view/subscription_plan_screen.dart';
import '../../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import '../../../app/core/shell/home_shell_controller.dart';
import '../../../app/navigation/routes/routes.dart';
import 'helpers/pose_start_flow_helper.dart';
import 'helpers/home_screen_utils.dart';
import 'helpers/routine_today_progress_helper.dart';

class TodayRoutineDetailPage extends StatefulWidget {
  final int routineId;
  final String routineName;
  final String dayKey;
  final String? userId;
  final Map? routineMetadata;
  final bool embeddedInShell;
  /// When true, today's weekday is not in the routine schedule — show the
  /// rest-day card in the pose area only (keep app bar and hub chrome).
  final bool noWeekdaySession;

  const TodayRoutineDetailPage({
    super.key,
    required this.routineId,
    required this.routineName,
    required this.dayKey,
    this.userId,
    this.routineMetadata,
    this.embeddedInShell = false,
    this.noWeekdaySession = false,
  });

  @override
  State<TodayRoutineDetailPage> createState() =>
      _TodayRoutineDetailPageState();
}

class _TodayRoutineDetailPageState extends State<TodayRoutineDetailPage>
    with WidgetsBindingObserver, RouteAware {
  late final _TodayRoutineDetailController c;
  final _hubSearchKey = GlobalKey<TodayYogaHubSearchStripState>();
  ModalRoute? _route;
  bool _hasLoadedOnEnter = false;
  static const int _initialYogaPoseCount = 4;
  bool _showAllYogas = false;

  Future<void> _onSystemBack() async {
    if (_hubSearchKey.currentState?.closeIfOpen() ?? false) {
      return;
    }
    if (widget.embeddedInShell) {
      if (Get.isRegistered<HomeShellController>()) {
        Get.find<HomeShellController>().openTab(HomeShellController.homeTabIndex);
      }
      return;
    }
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
      return;
    }
    context.go(Routes.yogaHome);
  }

  bool _isServerTestUser() =>
      Globals.sharedPreferences.getBool('is_test_user') ?? false;

  @override
  void initState() {
    super.initState();
    c = Get.put(
      _TodayRoutineDetailController(
        routineId: widget.routineId,
        dayKey: widget.dayKey,
        routineMetadata: widget.routineMetadata,
        userId: widget.userId,
        noWeekdaySession: widget.noWeekdaySession,
      ),
      tag: 'today-detail-${widget.routineId}-${widget.dayKey}',
      permanent: false,
    );
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && _route == null) {
      _route = route;
      final routesObserver = _findRoutesObserver();
      routesObserver?.subscribe(this, route);
    }
    if (!_hasLoadedOnEnter) {
      _hasLoadedOnEnter = true;
      if (widget.noWeekdaySession) {
        c.setNoWeekdaySessionIdle();
      } else {
        c.loadTodayYogas(forceRefresh: true);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      c.loadTodayYogas(forceRefresh: true);
    }
  }

  @override
  void didPopNext() {
    c.loadTodayYogas(forceRefresh: true);
  }

  @override
  void dispose() {
    final routesObserver = _findRoutesObserver();
    if (_route != null) {
      routesObserver?.unsubscribe(this);
    }
    WidgetsBinding.instance.removeObserver(this);
    c.cancelPendingLoads();
    super.dispose();
  }

  RouteObserver? _findRoutesObserver() {
    try {
      return Get.find<RouteObserver>();
    } catch (_) {}
    try {
      final nav = Get.key.currentState;
      if (nav != null) {
        for (final o in nav.widget.observers) {
          if (o is RouteObserver) return o;
        }
      }
    } catch (_) {}
    return null;
  }

 

  Future<void> _openYogaDetailPage(
    BuildContext context,
    Map<String, dynamic> yoga,
  ) async {
    final plan = YogaSessionPlan.redoFromPose(
      scheduledPoses: c.todayYogas.toList(),
      tappedPose: yoga,
    );

    final List<Map<String, dynamic>> poses;
    final List<String> names;
    final int initialIndex;

    if (plan.isEmpty) {
      poses = [yoga];
      names = [RoutineTodayProgressHelper.poseDisplayName(yoga)];
      initialIndex = 0;
    } else {
      poses = plan.poses;
      names = plan.names;
      initialIndex = plan.initialIndex;
    }

    final startPose = poses[initialIndex];
    final yogaName = RoutineTodayProgressHelper.poseDisplayName(startPose);
    final startYogaId = startPose['yoga_id'] as int?;
    final yogaCodeId = startPose['yoga_code_id'] as int? ?? startYogaId;
    final sets = (startPose['sets'] as int?) ?? 3;
    final seconds = (startPose['seconds'] as int?) ?? 20;

    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => YogaDetailPage(
          yogaName: yogaName,
          allYogaNames: names,
          routineId: widget.routineId,
          yogaId: startYogaId,
          yogaCodeId: yogaCodeId,
          categoryId: startPose['category_id'] as int?,
          sets: sets,
          seconds: seconds,
          initialYogaIndex: initialIndex,
        ),
      ),
    );
    if (mounted) {
      c.loadTodayYogas(forceRefresh: true);
    }
  }

  Future<void> _startYoga(BuildContext context, Map<String, dynamic> yoga) async {
    final yogaAvailable = ProductUiConfig.planGatedContentAvailable(
      yoga['is_available'] as bool? ??
          yoga['yoga_detail']?['is_available'] as bool? ??
          true,
    );
    if (!YogaTestMode.enabled && !yogaAvailable) {
      pushSubscriptionPlans(context);
      return;
    }

    if (_isServerTestUser()) {
      await _openYogaDetailPage(context, yoga);
      return;
    }

    final yogaId = yoga['yoga_id'] as int?;
    final accuracy =
        yogaId != null ? c.accuracyByYoga[yogaId] : null;

    final allowed = await PoseStartFlowHelper.ensureCanStartPose(
      context: context,
      routineId: widget.routineId,
      scheduledPose: yoga,
      recordYogas: c.todayProgressRecords.toList(),
      accuracyOverride: accuracy,
    );
    if (!allowed || !context.mounted) return;

    final plan = c.sessionPlanForPose(yoga);
    if (plan.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This pose is already completed. Starting the next remaining pose.',
          ),
        ),
      );
      final fallback = c.firstIncompletePose();
      if (fallback == null) return;
      return _startYoga(context, fallback);
    }

    final startPose = plan.poses[plan.initialIndex];
    final yogaName = RoutineTodayProgressHelper.poseDisplayName(startPose);
    final startYogaId = startPose['yoga_id'] as int?;
    final yogaCodeId = startPose['yoga_code_id'] as int? ?? startYogaId;
    final sets = (startPose['sets'] as int?) ?? 3;
    final seconds = (startPose['seconds'] as int?) ?? 20;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => YogaDetailPage(
          yogaName: yogaName,
          allYogaNames: plan.names,
          routineId: widget.routineId,
          yogaId: startYogaId,
          yogaCodeId: yogaCodeId,
          categoryId: startPose['category_id'] as int?,
          sets: sets,
          seconds: seconds,
          initialYogaIndex: plan.initialIndex,
        ),
      ),
    ).then((_) {
      // Force a full refresh when coming back from doing yoga to update
      // all percentage badges and completion states on the cards.
      if (mounted) {
        c.loadTodayYogas(forceRefresh: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isTestUser = _isServerTestUser();
    // Keep Scaffold outside Obx so FAB Hero is not duplicated during reactive rebuilds.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _onSystemBack();
      },
      child: Scaffold(
      backgroundColor: HomeScreenTheme.routineDetailPageBackground(context),
      endDrawer: widget.embeddedInShell ? null : CustomDrawer(),
      appBar: RoutineYogaDetailAppBar(
        title: widget.routineName,
        showBackButton: !widget.embeddedInShell,
        showHomeButton: !widget.embeddedInShell,
        showTitleInBar: !widget.embeddedInShell,
        onMenuTap: widget.embeddedInShell
            ? () {
                if (Get.isRegistered<HomeShellController>()) {
                  Get.find<HomeShellController>().openEndDrawer();
                }
              }
            : null,
      ),
      body: Obx(() {
        final noSessionCard = _showNoSessionThisWeekday();
        final showFatalError = !noSessionCard &&
            c.errorMessage.value != null &&
            c.todayYogas.isEmpty &&
            !c.isLoading.value &&
            !c.isRefreshingYogas.value;
        if (showFatalError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.info_outline,
                      size: 64, color: HomeScreenTheme.subtleText(context)),
                  const SizedBox(height: 16),
                  Text(
                    c.errorMessage.value!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: HomeScreenTheme.mutedText(context)),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => c.loadTodayYogas(forceRefresh: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                      foregroundColor: AppColors.white,
                    ),
                    child: const Text("Retry"),
                  ),
                ],
              ),
            ),
          );
        }
        return isTestUser
            ? _buildTabView(context, isTestUser)
            : _buildListView(context, isTestUser);
      }),
    ),
    );
  }

  void _startSessionJourney(BuildContext context, bool isTestUser) {
    final next = isTestUser
        ? (c.todayYogas.isEmpty ? null : c.todayYogas.first)
        : c.firstIncompletePose();
    if (next == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'All poses for today are already completed. Great job!',
          ),
        ),
      );
      return;
    }
    _startYoga(context, next);
  }

  Widget _routineNameRow(BuildContext context) {
    return TodayRoutineNameChangeRow(
      routineName: widget.routineName,
      onChange: () => openRoutineSelectionFromTodayPage(
        context,
        currentRoutineId: widget.routineId,
        embeddedInShell: widget.embeddedInShell,
        onSameRoutineRefresh: () => c.loadTodayYogas(forceRefresh: true),
      ),
    );
  }

  Widget _insightCardsRow(BuildContext context) {
    return Obx(() {
      c.completedCount.value;
      final total = c.todayYogas.length;
      return TodayInsightCardsRow(
        completed: c.completedCount.value,
        total: total,
        onCreateCustomRoutine: () => openCreateCustomRoutine(context),
      );
    });
  }

  Widget _sessionHeroCard(BuildContext context, bool isTestUser) {
    return Obx(() {
      final yogas = c.todayYogas.toList();
      if (yogas.isEmpty) return const SizedBox.shrink();
      return TodaySessionHeroCard(
        routineName: widget.routineName,
        todayYogas: yogas,
        onStartSession: () => _startSessionJourney(context, isTestUser),
      );
    });
  }

  Widget _trackActivityCard(BuildContext context) {
    return TodayTrackActivityCard(
      onTap: () => HomeActivityNavigation.openActivity(context),
    );
  }

  Widget _hubSearchStrip(BuildContext context, bool isTestUser) {
    return Obx(() {
      final list = c.todayYogas.toList();
      c.completedCount.value;
      c.todayProgressRecords.length;
      return TodayYogaHubSearchStrip(
        key: _hubSearchKey,
        yogas: list,
        progressFor: c.poseProgressFor,
        isTestUser: isTestUser,
        onPoseAction: (yoga) => _startYoga(context, yoga),
      );
    });
  }

  double _listBottomGap(BuildContext context) {
    if (widget.embeddedInShell) {
      return FeatureShellScrollPadding.list(context).bottom;
    }
    return 24;
  }

  Widget _buildYogaPoseGridCard(
    BuildContext context,
    Map<String, dynamic> yoga,
    bool isTestUser, {
    String? keyPrefix,
  }) {
    final yogaName = (yoga['yoga_name'] ??
            yoga['name'] ??
            yoga['yoga_detail']?['title'] ??
            'Yoga Pose')
        .toString();
    final sets = (yoga['sets'] as int?) ?? 3;
    final seconds = (yoga['seconds'] as int?) ?? 20;
    final yogaId = yoga['yoga_id'] as int?;
    final imageUrl = (yoga['image_url'] as String?) ??
        (yoga['yoga_detail']?['image_url'] as String?);
    final progress = c.poseProgressFor(yoga);
    final isCompleted = progress.isFullyDone;
    final accuracy = progress.accuracyPercent;
    final yogaAvailable = ProductUiConfig.planGatedContentAvailable(
      yoga['is_available'] as bool? ??
          yoga['yoga_detail']?['is_available'] as bool? ??
          true,
    );
    final blocked = progress.partialContinueExhausted;
    final partial = progress.hasAnyProgress && !isCompleted && !blocked;
    final envTest = YogaTestMode.enabled;

    return YogaPoseCard(
      key: keyPrefix != null ? ValueKey('$keyPrefix-$yogaId-$yogaName') : null,
      yogaName: yogaName,
      sets: sets,
      seconds: seconds,
      isCompleted: isCompleted,
      isTestUser: isTestUser,
      allowRepeatStart: envTest,
      onStart: (envTest || yogaAvailable)
          ? () => _startYoga(context, yoga)
          : null,
      imageUrl: imageUrl,
      accuracy: accuracy,
      isAvailable: envTest || yogaAvailable,
      achievedSecondsTotal: progress.achievedSecondsTotal,
      requiredSecondsTotal: progress.requiredSecondsTotal,
      timePercent: progress.timePercent.round(),
      actionLabel: progress.actionLabel,
      isPartialProgress: partial,
      isBlockedIncomplete: blocked,
    );
  }

  int _maxAvailablePoses(int listLength, bool isPro, int freeLimit) {
    if (YogaTestMode.enabled) return listLength;
    return isPro ? listLength : listLength.clamp(0, freeLimit);
  }

  int _visiblePoseCount(int listLength, bool isPro, int freeLimit) {
    final maxAvailable = _maxAvailablePoses(listLength, isPro, freeLimit);
    if (_showAllYogas) return maxAvailable;
    return maxAvailable.clamp(0, _initialYogaPoseCount);
  }

  Widget _buildYogaGridExpandControl(
    BuildContext context, {
    required int listLength,
    required bool isPro,
    required int freeLimit,
  }) {
    final maxAvailable = _maxAvailablePoses(listLength, isPro, freeLimit);
    if (maxAvailable <= _initialYogaPoseCount) {
      return const SizedBox.shrink();
    }

    final accent = HomeScreenTheme.detailPrimary(context);

    if (!_showAllYogas) {
      final hidden = maxAvailable - _initialYogaPoseCount;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: Center(
          child: TextButton.icon(
            onPressed: () => setState(() => _showAllYogas = true),
            icon: Icon(Icons.expand_more_rounded, color: accent),
            label: Text(
              'Show $hidden more',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Center(
        child: TextButton.icon(
          onPressed: () => setState(() => _showAllYogas = false),
          icon: Icon(
            Icons.expand_less_rounded,
            color: HomeScreenTheme.mutedText(context),
          ),
          label: Text(
            'Show less',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              color: HomeScreenTheme.mutedText(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabView(BuildContext context, bool isTestUser) {
    final isPro = SubscriptionController.hasFeature('yoga');
    const freeLimit = 3;

    return Obx(
      () {
        c.isLoading.value;
        c.isRefreshingYogas.value;
        c.yogaShimmerCount.value;
        final showShimmer = _showYogaShimmer();
        final noSessionCard = _showNoSessionThisWeekday();
        final tabCount =
            showShimmer ? 1 : c.categoryGroups.length.clamp(1, 999);
        return DefaultTabController(
        length: tabCount,
        child: Column(
          children: [
            _hubSearchStrip(context, isTestUser),
            _sessionHeroCard(context, isTestUser),
            _routineNameRow(context),
            _insightCardsRow(context),
            _trackActivityCard(context),
            const TodayYogaPosesSectionHeader(),
            if (noSessionCard)
              const Expanded(
                child: SingleChildScrollView(
                  physics: AlwaysScrollableScrollPhysics(),
                  child: YogaSectionRestDayState(),
                ),
              )
            else if (showShimmer)
              const SizedBox.shrink()
            else
            TabBar(
              isScrollable: true,
              labelColor: HomeScreenTheme.tabSelected(context),
              unselectedLabelColor: HomeScreenTheme.tabUnselected(context),
              labelStyle: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
              ),
              tabs: c.categoryGroups.keys.map((categoryName) {
                return Tab(text: categoryName);
              }).toList(),
            ),
            if (!noSessionCard)
            Expanded(
              child: showShimmer
                  ? RefreshIndicator(
                      onRefresh: () async {
                        await c.loadTodayYogas(forceRefresh: true);
                      },
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          YogaPoseGridShimmerSliver(
                            itemCount: c.yogaShimmerCount.value,
                          ),
                          SliverToBoxAdapter(
                            child: SizedBox(height: _listBottomGap(context)),
                          ),
                        ],
                      ),
                    )
                  : TabBarView(
                children: c.categoryGroups.values.map((yogaList) {
                  return RefreshIndicator(
                    onRefresh: () async {
                      await c.loadTodayYogas(forceRefresh: true);
                    },
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            YogaPoseGridLayout.horizontalPadding,
                            YogaPoseGridLayout.gridTopGap,
                            YogaPoseGridLayout.horizontalPadding,
                            0,
                          ),
                          sliver: SliverGrid(
                            gridDelegate:
                                YogaPoseGridLayout.gridDelegate(context),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final yoga = yogaList[index];
                                return _buildYogaPoseGridCard(
                                  context,
                                  yoga,
                                  isTestUser,
                                  keyPrefix: 'tab',
                                );
                              },
                              childCount: _visiblePoseCount(
                                yogaList.length,
                                isPro,
                                freeLimit,
                              ),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: _buildYogaGridExpandControl(
                            context,
                            listLength: yogaList.length,
                            isPro: isPro,
                            freeLimit: freeLimit,
                          ),
                        ),
                        if (!isPro && yogaList.length > freeLimit)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                              child: GestureDetector(
                                onTap: () => Get.to(
                                  () => const SubscriptionPlanScreen(),
                                ),
                                child: Text(
                                  'Upgrade to Pro for more poses',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    color: AppColors.primaryColor,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        SliverToBoxAdapter(
                          child: SizedBox(height: _listBottomGap(context)),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      );
      },
    );
  }

  bool _showYogaShimmer() {
    final refreshing = c.isRefreshingYogas.value;
    final loading = c.isLoading.value;
    final empty = c.todayYogas.isEmpty;
    if (widget.noWeekdaySession) return false;
    return refreshing || (loading && empty);
  }

  /// Reads [c] observables first so callers inside [Obx] stay valid for GetX.
  bool _showNoSessionThisWeekday() {
    final empty = c.todayYogas.isEmpty;
    final loading = c.isLoading.value;
    final refreshing = c.isRefreshingYogas.value;
    final err = c.errorMessage.value;
    if (widget.noWeekdaySession) return true;
    return empty &&
        !loading &&
        !refreshing &&
        (err == null || err == 'No yogas scheduled for today');
  }

  Widget _buildListView(BuildContext context, bool isTestUser) {
    return Obx(() {
      c.completedCount.value;
      c.isLoading.value;
      c.isRefreshingYogas.value;
      c.yogaShimmerCount.value;
      final yogaCount = c.todayYogas.length;
      final isPro = SubscriptionController.hasFeature('yoga');
      const freeLimit = 3;
      final envTest = YogaTestMode.enabled;
      final visibleCount = envTest
          ? yogaCount
          : _visiblePoseCount(yogaCount, isPro, freeLimit);
      final showProUpsell = !envTest && !isPro && yogaCount > freeLimit;
      final showShimmer = _showYogaShimmer();
      final noSessionCard = _showNoSessionThisWeekday();

      return RefreshIndicator(
        onRefresh: () async {
          await c.loadTodayYogas(forceRefresh: true);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _hubSearchStrip(context, isTestUser),
            ),
            SliverToBoxAdapter(
              child: _sessionHeroCard(context, isTestUser),
            ),
            SliverToBoxAdapter(child: _routineNameRow(context)),
            SliverToBoxAdapter(child: _insightCardsRow(context)),
            SliverToBoxAdapter(child: _trackActivityCard(context)),
            const SliverToBoxAdapter(child: TodayYogaPosesSectionHeader()),
            if (noSessionCard)
              const SliverToBoxAdapter(child: YogaSectionRestDayState())
            else if (showShimmer)
              YogaPoseGridShimmerSliver(itemCount: c.yogaShimmerCount.value)
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  YogaPoseGridLayout.horizontalPadding,
                  YogaPoseGridLayout.gridTopGap,
                  YogaPoseGridLayout.horizontalPadding,
                  0,
                ),
                sliver: SliverGrid(
                  gridDelegate: YogaPoseGridLayout.gridDelegate(context),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final yoga = c.todayYogas[index];
                      return _buildYogaPoseGridCard(
                        context,
                        yoga,
                        isTestUser,
                        keyPrefix: 'list',
                      );
                    },
                    childCount: visibleCount,
                  ),
                ),
              ),
            if (!showShimmer)
              SliverToBoxAdapter(
                child: _buildYogaGridExpandControl(
                  context,
                  listLength: yogaCount,
                  isPro: isPro,
                  freeLimit: freeLimit,
                ),
              ),
            if (showProUpsell)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: GestureDetector(
                    onTap: () =>
                        Get.to(() => const SubscriptionPlanScreen()),
                    child: Text(
                      'Upgrade to Pro for more poses',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        color: AppColors.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: SizedBox(height: _listBottomGap(context)),
            ),
          ],
        ),
      );
    });
  }
}

class _TodayRoutineDetailController extends GetxController {
  _TodayRoutineDetailController({
    required this.routineId,
    required this.dayKey,
    required this.routineMetadata,
    required this.userId,
    required this.noWeekdaySession,
  });

  final int routineId;
  final String dayKey;
  final Map? routineMetadata;
  final String? userId;
  final bool noWeekdaySession;

  final RxList<Map<String, dynamic>> todayYogas = <Map<String, dynamic>>[].obs;
  final RxMap<String, List<Map<String, dynamic>>> categoryGroups =
      <String, List<Map<String, dynamic>>>{}.obs;
  final RxBool isLoading = true.obs;
  final RxBool isRefreshingYogas = false.obs;
  final RxInt yogaShimmerCount = 4.obs;
  final RxnString errorMessage = RxnString();
  final RxInt completedCount = 0.obs;
  final RxMap<int, bool> completionStatus = <int, bool>{}.obs;
  final RxMap<int, double?> accuracyByYoga = <int, double?>{}.obs;
  final RxList<Map<String, dynamic>> todayProgressRecords =
      <Map<String, dynamic>>[].obs;

  final _progressService = RoutineProgressService();
  int _loadGeneration = 0;

  void cancelPendingLoads() {
    _loadGeneration++;
  }

  bool _isStaleLoad(int generation) =>
      isClosed || generation != _loadGeneration;

  @override
  void onClose() {
    cancelPendingLoads();
    super.onClose();
  }

  @override
  void onInit() {
    super.onInit();
    _hydrateFromCachedMetadata();
  }

  void setNoWeekdaySessionIdle() {
    isLoading.value = false;
    isRefreshingYogas.value = false;
    errorMessage.value = null;
    todayYogas.clear();
    categoryGroups.clear();
  }

  void _hydrateFromCachedMetadata() {
    if (noWeekdaySession) return;
    final resolved = RoutineTodayProgressHelper.resolveTodayYogas(
      routine: null,
      fallbackMetadata: routineMetadata,
      dayKey: dayKey,
    );
    if (resolved.yogas.isEmpty) return;
    categoryGroups.assignAll(resolved.groups);
    todayYogas.assignAll(
      resolved.yogas
          .map((y) => Map<String, dynamic>.from(y))
          .toList(),
    );
    isLoading.value = false;
    errorMessage.value = null;
  }

  void _applyResolvedYogas({
    required Map<String, dynamic>? routine,
  }) {
    final resolved = RoutineTodayProgressHelper.resolveTodayYogas(
      routine: routine,
      fallbackMetadata: routineMetadata,
      dayKey: dayKey,
    );
    categoryGroups.assignAll(resolved.groups);
    todayYogas.assignAll(
      resolved.yogas
          .map((y) => Map<String, dynamic>.from(y))
          .toList(),
    );
  }

  Future<void> loadTodayYogas({bool forceRefresh = false}) async {
    if (noWeekdaySession) {
      setNoWeekdaySessionIdle();
      return;
    }
    final generation = ++_loadGeneration;
    final hadYogas = todayYogas.isNotEmpty;
    final previousCount = todayYogas.length;
    try {
      if (_isStaleLoad(generation)) return;
      errorMessage.value = null;
      if (hadYogas) {
        isRefreshingYogas.value = true;
        yogaShimmerCount.value = previousCount.clamp(2, 12);
      } else {
        isLoading.value = true;
        yogaShimmerCount.value = 4;
        todayYogas.clear();
        categoryGroups.clear();
      }

      try {
        final baseUrl = EnvConfig.baseUrl;
        final uid = Globals.sharedPreferences.getString('user_id');
        if (uid != null && uid.isNotEmpty) {
          final res = await GetConnect()
              .get('$baseUrl/user_info/$uid')
              .timeout(const Duration(seconds: 8));
          if (res.status.isOk &&
              res.body != null &&
              res.body['status'] == 'success' &&
              res.body['data'] != null) {
            final bool isTestUser =
                res.body['data']['is_test_user'] ?? false;
            await Globals.sharedPreferences.setBool(
              'is_test_user',
              isTestUser,
            );
          }
        }
      } catch (e) {
        debugPrint('[TodayRoutineDetail] Failed to refresh is_test_user: $e');
      }

      if (_isStaleLoad(generation)) return;

      Map<String, dynamic>? freshRoutine;
      final resolvedUid =
          userId ?? Globals.sharedPreferences.getString('user_id') ?? '';
      if (Get.isRegistered<RoutineService>()) {
        freshRoutine = await Get.find<RoutineService>()
            .getSingleRoutine(
              routineId,
              userId: resolvedUid.isEmpty ? null : resolvedUid,
              protected: true,
              dayOnly: true,
            )
            .timeout(const Duration(seconds: 12));
      }
      freshRoutine ??= await _fetchRoutineFreshFromNetwork();
      if (_isStaleLoad(generation)) return;

      if (freshRoutine != null && Get.isRegistered<HomeController>()) {
        try {
          Get.find<HomeController>().state.routineById[routineId] =
              HomeScreenUtils.deepCloneJsonMap(freshRoutine);
        } catch (_) {}
      }

      _applyResolvedYogas(routine: freshRoutine);

      if (_isStaleLoad(generation)) return;

      if (todayYogas.isEmpty) {
        errorMessage.value = 'No yogas scheduled for today';
        return;
      }

      unawaited(
        loadProgressData().timeout(
          const Duration(seconds: 12),
          onTimeout: () {
            debugPrint('[TodayRoutineDetail] loadProgressData timed out');
          },
        ),
      );
    } catch (e, st) {
      debugPrint('[TodayRoutineDetail] loadTodayYogas error: $e\n$st');
      if (_isStaleLoad(generation)) return;
      if (todayYogas.isEmpty) {
        errorMessage.value = 'Error loading yoga data: ${e.toString()}';
      }
    } finally {
      if (!_isStaleLoad(generation)) {
        isLoading.value = false;
        isRefreshingYogas.value = false;
      }
    }
  }

  Future<Map<String, dynamic>?> _fetchRoutineFreshFromNetwork() async {
    try {
      final base = '${EnvConfig.baseUrl}/yoga-routines/basic/$routineId';
      final isTestUser = Globals.sharedPreferences.getBool('is_test_user') ?? false;
      final email = Globals.sharedPreferences.getString('email');
      final uid = userId ?? Globals.sharedPreferences.getString('user_id');
      final ts = DateTime.now().millisecondsSinceEpoch;
      final qs = StringBuffer('include_yoga=1&is_test_user=$isTestUser&_t=$ts');
      final dayParams = buildRoutineDayQueryParams(dayOnly: true);
      for (final entry in dayParams.entries) {
        qs.write('&${entry.key}=${Uri.encodeComponent('${entry.value}')}');
      }
      if (uid != null && uid.isNotEmpty) qs.write('&user_id=${Uri.encodeComponent(uid)}');
      if (email != null && email.isNotEmpty) qs.write('&email=${Uri.encodeComponent(email)}');
      final url = '$base?$qs';
      debugPrint('[TodayRoutineDetail] 🌐 FRESH ROUTINE FETCH: $url');
      final res = await GetConnect().get(url).timeout(
        const Duration(seconds: 15),
      );
      if (res.status.isOk) {
        final body = res.body;
        List arr = const [];
        if (body is Map && body['data'] is List) {
          arr = body['data'] as List;
        } else if (body is List) {
          arr = body;
        } else if (body is Map && (body['routine_yoga_id'] != null || body['id'] != null)) {
          arr = [body];
        }
        if (arr.isNotEmpty && arr.first is Map) {
          final r = Map<String, dynamic>.from(arr.first as Map);
          if (Get.isRegistered<RoutineService>()) {
            try {
              await Get.find<RoutineService>().mergeSingleRoutineIntoCache(
                r,
                userId: (userId ?? '').isEmpty ? null : userId,
              );
            } catch (_) {}
          }
          return r;
        }
        debugPrint('[TodayRoutineDetail] ⚠️ Unexpected response shape: $body');
      } else {
        debugPrint('[TodayRoutineDetail] ⚠️ Routine fetch status: ${res.statusCode}');
      }
    } catch (e, st) {
      debugPrint('[TodayRoutineDetail] ❌ Fresh routine fetch failed: $e');
      debugPrint('[TodayRoutineDetail]    Stack: $st');
    }
    return null;
  }

 

  Future<void> loadProgressData() async {
    try {
      final uid = userId ??
          Globals.sharedPreferences.getString('user_id') ??
          Globals.sharedPreferences.getString('uid');
      if (uid == null || uid.isEmpty) return;

      await SessionAuthGate.ensureFreshAccessToken();

      await _progressService.init();
      final todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final tz = TimezoneUtils.deviceTz();
      final data = await _progressService.getRoutineRecords(
        uid,
        routineId,
        date: todayDate,
        tz: tz,
      );
      if (isClosed) return;
      final recordYogas =
          List<Map<String, dynamic>>.from(data['yogas'] as List? ?? []);
      todayProgressRecords.assignAll(recordYogas);

      final Map<int, bool> status = {};
      final Map<int, double?> accuracyMap = {};
      for (final yp in recordYogas) {
        final yogaId =
            (yp['yoga_id'] as int?) ?? int.tryParse('${yp['yoga_id']}');
        if (yogaId == null) continue;
        final summary = RoutineTodayProgressHelper.summarizePoseDayProgress(
          scheduledPose: _scheduledPoseForId(yogaId),
          recordYogas: recordYogas,
          routineId: routineId,
        );
        status[yogaId] = summary.isFullyDone;
        accuracyMap[yogaId] = summary.accuracyPercent;
      }

      completionStatus.assignAll(status);
      completedCount.value = RoutineTodayProgressHelper.countCompletedScheduledPoses(
        scheduledPoses: todayYogas.toList(),
        recordYogas: recordYogas,
        completionByYogaId: status,
      );
      accuracyByYoga.assignAll(accuracyMap);
    } catch (e) {
      debugPrint('Error loading progress: $e');
    }
  }

  Map<String, dynamic> _scheduledPoseForId(int yogaId) {
    for (final pose in todayYogas) {
      final id = pose['yoga_id'];
      final parsed = id is int ? id : int.tryParse('$id');
      if (parsed == yogaId) return pose;
    }
    return {'yoga_id': yogaId, 'sets': 3, 'seconds': 20};
  }

  PoseDayProgressSummary poseProgressFor(Map<String, dynamic> pose) {
    final yogaId = pose['yoga_id'];
    final id = yogaId is int ? yogaId : int.tryParse('$yogaId');
    return RoutineTodayProgressHelper.summarizePoseDayProgress(
      scheduledPose: pose,
      recordYogas: todayProgressRecords.toList(),
      routineId: routineId,
      accuracyOverride: id != null ? accuracyByYoga[id] : null,
    );
  }

  bool isPoseDoneForSession(Map<String, dynamic> pose) {
    return poseProgressFor(pose).isFullyDone;
  }

  YogaSessionPlan sessionPlanForPose(Map<String, dynamic>? tappedPose) {
    if (YogaTestMode.enabled && tappedPose != null) {
      return YogaSessionPlan.redoFromPose(
        scheduledPoses: todayYogas.toList(),
        tappedPose: tappedPose,
      );
    }
    return RoutineTodayProgressHelper.buildYogaSessionPlan(
      scheduledPoses: todayYogas.toList(),
      recordYogas: todayProgressRecords.toList(),
      tappedPose: tappedPose,
      completionByYogaId: completionStatus,
    );
  }

  Map<String, dynamic>? firstIncompletePose() {
    for (final pose in todayYogas) {
      if (!isPoseDoneForSession(pose)) return pose;
    }
    return null;
  }
}
