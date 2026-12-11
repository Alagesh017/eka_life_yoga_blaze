// ignore_for_file: library_private_types_in_public_api

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../subscription/subscription_navigation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/config/product_ui_config.dart';
import '../../../app/core/auth/session_auth_gate.dart';
import '../../../app/common/utils/timezone_utils.dart';
import '../../../styles/themes/app_colors.dart';
import 'helpers/home_screen_theme.dart';
import '../../../widgets/drawer/view/drawer_view.dart';
import '../widgets/routine/routine_detail/routine_yoga_detail_app_bar.dart';
import '../widgets/routine/routine_detail/today_progress_card.dart';
import '../widgets/routine/routine_detail/yoga_pose_card.dart';
import '../widgets/routine/routine_detail/yoga_pose_grid_layout.dart';
import 'yoga_detail_page.dart';
import '../controller/home_controller.dart';
import '../service/routine_service.dart';
import '../service/routine_day_query.dart';
import '../../yoga/camera_view/services/routine_progress_service.dart';
import '../../../app/core/config/env_config.dart';
import '../../subscription/controller/subscription_controller.dart';
import '../../subscription/view/subscription_plan_screen.dart';
import '../../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import '../../../app/common/widgets_lib/shared_widgets/glass_bottom_nav_bar.dart';
import '../../../app/core/shell/home_shell_controller.dart';
import '../../../widgets/app_loader/app_loading_overlay.dart';
import 'helpers/pose_start_flow_helper.dart';
import 'helpers/routine_today_progress_helper.dart';

class TodayRoutineDetailPage extends StatefulWidget {
  final int routineId;
  final String routineName;
  final String dayKey;
  final String? userId;
  final Map? routineMetadata;
  final bool embeddedInShell;

  const TodayRoutineDetailPage({
    super.key,
    required this.routineId,
    required this.routineName,
    required this.dayKey,
    this.userId,
    this.routineMetadata,
    this.embeddedInShell = false,
  });

  @override
  State<TodayRoutineDetailPage> createState() =>
      _TodayRoutineDetailPageState();
}

class _TodayRoutineDetailPageState extends State<TodayRoutineDetailPage>
    with WidgetsBindingObserver, RouteAware {
  late final _TodayRoutineDetailController c;
  ModalRoute? _route;
  bool _hasLoadedOnEnter = false;

  @override
  void initState() {
    super.initState();
    c = Get.put(
      _TodayRoutineDetailController(
        routineId: widget.routineId,
        dayKey: widget.dayKey,
        routineMetadata: widget.routineMetadata,
        userId: widget.userId,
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
      c.loadTodayYogas(forceRefresh: true);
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
    if (!yogaAvailable) {
      pushSubscriptionPlans(context);
      return;
    }

    final isTestUser =
        Globals.sharedPreferences.getBool('is_test_user') ?? false;
    if (isTestUser) {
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

  String get _startRoutineFabHeroTag =>
      'today_routine_start_${widget.routineId}_${widget.dayKey}';

  @override
  Widget build(BuildContext context) {
    final isTestUser =
        Globals.sharedPreferences.getBool('is_test_user') ?? false;
    // Keep Scaffold outside Obx so FAB Hero is not duplicated during reactive rebuilds.
    final shellFabInset = widget.embeddedInShell
        ? GlassBottomNavBar.reservedHeight(context)
        : 0.0;

    return Scaffold(
      backgroundColor: HomeScreenTheme.routineDetailPageBackground(context),
      endDrawer: widget.embeddedInShell ? null : CustomDrawer(),
      appBar: RoutineYogaDetailAppBar(
        title: widget.routineName,
        showBackButton: !widget.embeddedInShell,
        onMenuTap: widget.embeddedInShell
            ? () {
                if (Get.isRegistered<HomeShellController>()) {
                  Get.find<HomeShellController>().openEndDrawer();
                }
              }
            : null,
      ),
      body: Obx(() {
        if (c.isLoading.value) {
          return const AppFullScreenLoader(
            message: 'Loading today\'s routine',
            statusLines: [
              'Fetching your plan for today…',
              'Syncing yoga poses…',
            ],
          );
        }
        if (c.errorMessage.value != null) {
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
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: shellFabInset),
        child: Obx(() {
        if (c.isLoading.value || c.todayYogas.isEmpty) {
          return const SizedBox.shrink();
        }
        return FloatingActionButton.extended(
          heroTag: _startRoutineFabHeroTag,
          onPressed: () {
            final next = isTestUser
                ? c.todayYogas.first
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
          },
          backgroundColor: AppColors.primaryColor,
          foregroundColor: AppColors.white,
          icon: const Icon(Icons.play_arrow_rounded, size: 22),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Start Routine',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: 10),
              const Icon(Icons.arrow_forward_rounded, size: 20),
            ],
          ),
        );
      }),
      ),
    );
  }

  double _listBottomGap(BuildContext context) {
    if (widget.embeddedInShell) {
      return FeatureShellScrollPadding.list(context).bottom;
    }
    return 80;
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

    return YogaPoseCard(
      key: keyPrefix != null ? ValueKey('$keyPrefix-$yogaId-$yogaName') : null,
      yogaName: yogaName,
      sets: sets,
      seconds: seconds,
      isCompleted: isCompleted,
      isTestUser: isTestUser,
      onStart: !yogaAvailable
          ? null
          : isTestUser
              ? () => _startYoga(context, yoga)
              : (isCompleted || blocked)
                  ? null
                  : () => _startYoga(context, yoga),
      imageUrl: imageUrl,
      accuracy: accuracy,
      isAvailable: yogaAvailable,
      achievedSecondsTotal: progress.achievedSecondsTotal,
      requiredSecondsTotal: progress.requiredSecondsTotal,
      timePercent: progress.timePercent.round(),
      actionLabel: progress.actionLabel,
      isPartialProgress: partial,
      isBlockedIncomplete: blocked,
    );
  }

  Widget _buildTabView(BuildContext context, bool isTestUser) {
    final isPro = SubscriptionController.hasFeature('yoga');
    const freeLimit = 3;

    return Obx(
      () => DefaultTabController(
        length: c.categoryGroups.length,
        child: Column(
          children: [
            TodayProgressCard(
              completed: c.completedCount.value,
              total: c.todayYogas.length,
            ),
            const TodayYogaPosesSectionHeader(),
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
            Expanded(
              child: TabBarView(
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
                              childCount: isPro
                                  ? yogaList.length
                                  : yogaList.length.clamp(0, freeLimit),
                            ),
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
            SizedBox(height: _listBottomGap(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildListView(BuildContext context, bool isTestUser) {
    return Obx(() {
      c.completedCount.value;
      final yogaCount = c.todayYogas.length;
      final isPro = SubscriptionController.hasFeature('yoga');
      const freeLimit = 3;
      final visibleCount =
          isPro ? yogaCount : yogaCount.clamp(0, freeLimit);
      final showProUpsell = !isPro && yogaCount > freeLimit;

      return RefreshIndicator(
        onRefresh: () async {
          await c.loadTodayYogas(forceRefresh: true);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: TodayProgressCard(
                completed: c.completedCount.value,
                total: yogaCount,
              ),
            ),
            const SliverToBoxAdapter(child: TodayYogaPosesSectionHeader()),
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
  });

  final int routineId;
  final String dayKey;
  final Map? routineMetadata;
  final String? userId;

  final RxList<Map<String, dynamic>> todayYogas = <Map<String, dynamic>>[].obs;
  final RxMap<String, List<Map<String, dynamic>>> categoryGroups =
      <String, List<Map<String, dynamic>>>{}.obs;
  final RxBool isLoading = true.obs;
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

  void _hydrateFromCachedMetadata() {
    final resolved = RoutineTodayProgressHelper.resolveTodayYogas(
      routine: null,
      fallbackMetadata: routineMetadata,
      dayKey: dayKey,
    );
    if (resolved.yogas.isEmpty) return;
    categoryGroups.assignAll(resolved.groups);
    todayYogas.assignAll(resolved.yogas);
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
    todayYogas.assignAll(resolved.yogas);
  }

  Future<void> loadTodayYogas({bool forceRefresh = false}) async {
    final generation = ++_loadGeneration;
    try {
      if (_isStaleLoad(generation)) return;
      isLoading.value = true;
      errorMessage.value = null;
      if (!forceRefresh && todayYogas.isNotEmpty) {
        // Keep cached metadata visible while refreshing.
      } else {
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
              freshRoutine;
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
