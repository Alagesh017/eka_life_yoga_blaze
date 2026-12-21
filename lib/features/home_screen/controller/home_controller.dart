// lib/features/yoga/home/controller/home_controller.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/common/utils/timezone_utils.dart';
import '../../../app/core/auth/session_auth_gate.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/config/product_ui_config.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/org/org_membership_prefs.dart';
import '../../../app/core/org/org_membership_service.dart';
import '../../../features/subscription/controller/subscription_controller.dart';
import '../../../utils/performance_logger.dart';
import '../service/home_service.dart';
import '../service/routine_service.dart';
import '../service/yoga_service.dart';
import '../service/routine_expiry_service.dart';
import '../service/user_program_prefs.dart';
import '../view/helpers/home_screen_utils.dart';
import '../view/helpers/home_weekly_progress_helper.dart';
import '../view/helpers/weekly_meditation_stats_helper.dart';
import '../view/helpers/weekly_step_stats_helper.dart';
import '../view/helpers/weekly_steps_chart_cache.dart';
import 'home_state.dart';

class HomeController extends GetxController {
  static HomeController get to => Get.find<HomeController>();

  final HomeService _homeService;
  final RoutineService _routineService;
  final YogaService _yogaService;

  final HomeState state;

  HomeController(
    this._homeService,
    this._routineService,
    this._yogaService, {
    HomeState? state,
  }) : state = state ?? HomeState();

  // Back-compat pass-through getters so existing UI keeps compiling
  RxInt get selectedDay => state.selectedDay;
  RxList<Map<String, dynamic>> get days => state.days;
  RxList<int> get userDayPrefs => state.userDayPrefs;
  RxMap<int, Map<String, dynamic>> get yogaById => state.yogaById;
  RxMap<int, List<Map<String, dynamic>>> get routinesByDayId =>
      state.routinesByDayId;

  // Add pass-through getters for HomeState dashboard fields
  double get monthlyKcal => state.monthlyKcal.value;
  int get monthlyHoldTime => state.monthlyHoldTime.value;
  List<double> get monthlyKcalData => state.monthlyKcalData;
  List<int> get monthlyHoldTimeData => state.monthlyHoldTimeData;
  List<String> get monthLabels => state.monthLabels;
  // Weekly getters (4-week current month)
  List<double> get weeklyKcalData => state.weeklyKcalData;
  List<int> get weeklyHoldTimeData => state.weeklyHoldTimeData;
  List<String> get weekLabels => state.weekLabels;
  bool get loadingDashboard => state.loadingDashboard.value;

  // Add pass-through getters for other HomeState fields used in UI
  int get selectedRoutineId => state.selectedRoutineId.value;
  String get selectedRoutineName => state.selectedRoutineName.value;
  String get selectedRoutineLevel => state.selectedRoutineLevel.value;
  bool get loadingPrefs => state.loadingPrefs.value;
  String get userName => state.userName.value;
  String get userId => state.userId.value;
  String get dayPreference => state.dayPreference.value;
  List<int> get selectedDaysList => state.selectedDaysList;

  // Convenience: fetch routine map by id (used by some views)
  Map<String, dynamic>? getRoutineById(int id) => state.routineById[id];

  // ------------- Lifecycle -------------

  @override
  void onInit() {
    super.onInit();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    PerformanceLogger.start('Home Bootstrap');
    state.isLoading.value = true;
    try {
      // ──────────────────────────────────────────────────────────────────
      // PHASE 1 — Critical path. Everything needed to paint the home
      // screen NOW. This phase NEVER awaits a network call. Even when
      // the backend is offline / slow / new install, the home screen
      // renders in under a second:
      //   • Prefs are local (SharedPreferences) — fast.
      //   • Days come from disk cache or a hardcoded ISO weekday list.
      //   • Routines come from disk cache (empty list on first launch is
      //     fine — the routines section just shows nothing for a beat
      //     while the background refresh runs).
      // ──────────────────────────────────────────────────────────────────
      PerformanceLogger.start('All Operations');

      // 1a. Prefs — already local, but reading SharedPreferences is async.
      await PerformanceLogger.measure('Load Prefs', () async {
        await loadUserFromPrefs();
        await refreshUserDayPrefs();
        await _loadSelectedRoutineIdFromPrefs();
      });

      _hydrateWeeklyStepsChartFromCache();

      // 1b. Days — synchronous (cache or hardcoded fallback).
      final daysSync = _homeService.getDaysSync();
      state.days.assignAll(daysSync);

      // 1c. Routines — synchronous read from SharedPreferences. May be
      // empty on a brand-new install; that's fine, PHASE 2 will fill it.
      final cachedRoutines = _routineService.getCachedBasicRoutinesSync();
      if (cachedRoutines.isNotEmpty) {
        _applyRoutinesData(cachedRoutines);
      }

      PerformanceLogger.end('All Operations');

      // Hydrate UI state after data is loaded.
      PerformanceLogger.start('Hydrate UI');
      await _hydrateSelectedRoutineDisplay();
      _selectTodayOrFirstPreferred();
      PerformanceLogger.end('Hydrate UI');

      // Home screen is renderable now. Drop the spinner BEFORE we touch
      // the network — the user can interact immediately while data
      // streams in via PHASE 2.
      state.isLoading.value = false;

      // ──────────────────────────────────────────────────────────────────
      // PHASE 2 — Deferred network refresh. All API calls happen here,
      // off the critical path. Errors are absorbed inside each fetcher
      // and a 10s connection timeout no longer affects first paint.
      // ──────────────────────────────────────────────────────────────────
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // ignore: discarded_futures
        _runDeferredBootstrap();
      });
    } catch (e) {
      debugPrint('Error during bootstrap: $e');
    } finally {
      // Defensive: in case PHASE 1 threw before we reset isLoading.
      if (state.isLoading.value) state.isLoading.value = false;
      PerformanceLogger.end('Home Bootstrap');
    }
  }

  void _applyRoutinesData(List<Map<String, dynamic>> data) {
    final owned = data
        .map((r) => HomeScreenUtils.deepCloneJsonMap(r))
        .toList();
    state.routines.assignAll(owned);
    state.routineById.clear();
    for (final r in owned) {
      final rid =
          r['id'] ?? r['routine_yoga_id'] ?? r['routine_id'] ?? r['routineId'];
      final ridInt = int.tryParse('$rid');
      if (ridInt != null) {
        state.routineById[ridInt] = r;
      }
    }
    _recomputeRoutinesByDay();
  }

  /// All network refreshes for the home screen. Runs after first paint
  /// so the user never sits on a loading spinner waiting for the
  /// backend. Each fetch swallows its own errors and updates state
  /// observables when (and if) data arrives.
  DateTime _currentWeekStartDate() {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    return DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
  }

  void _assignWeekDates(DateTime startDate) {
    state.dailyDates.value =
        List.generate(7, (i) => startDate.add(Duration(days: i)));
  }

  bool _isSameCalendarDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _weeklyStepsChartMatchesWeek(DateTime weekStart) {
    if (state.dailyDates.length != 7) return false;
    return _isSameCalendarDay(state.dailyDates.first, weekStart);
  }

  void _hydrateWeeklyStepsChartFromCache() {
    final startDate = _currentWeekStartDate();
    _assignWeekDates(startDate);
    final cached = WeeklyStepsChartCache.read();
    if (cached == null || !_isSameCalendarDay(cached.weekStart, startDate)) {
      return;
    }
    state.dailyStepsData.value = List<int>.from(cached.steps);
    state.dailyStepKcalData.value = List<double>.from(cached.kcal);
    state.weeklyStepsTotal.value =
        cached.steps.fold<int>(0, (sum, n) => sum + n);
  }

  /// Fast path: single step-history request for Mon–Sun (not /home/weekly-progress).
  Future<void> fetchWeeklyStepsChart() async {
    final isLoggedIn =
        Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
    if (!isLoggedIn) return;

    if (state.userId.value.isEmpty) {
      await loadUserFromPrefs();
    }
    final statsUserId = _resolveStatsUserId();
    if (statsUserId.isEmpty) return;

    final startDate = _currentWeekStartDate();
    _assignWeekDates(startDate);

    final dailySteps = List<int>.filled(7, 0);
    final dailyStepKcal = List<double>.filled(7, 0);
    try {
      await WeeklyStepStatsHelper.fetchWeekStepsChartOnly(
        userId: statsUserId,
        weekStart: startDate,
        dailySteps: dailySteps,
        dailyStepKcal: dailyStepKcal,
      );
    } catch (e) {
      debugPrint('[HomeController] fetchWeeklyStepsChart failed: $e');
      return;
    }

    state.dailyStepsData.value = dailySteps;
    state.dailyStepKcalData.value = dailyStepKcal;
    state.weeklyStepsTotal.value =
        dailySteps.fold<int>(0, (sum, n) => sum + n);

    final yogaKcal = state.dailyYogaKcalData;
    if (yogaKcal.length == 7) {
      state.dailyKcalData.value = List<double>.generate(
        7,
        (i) => yogaKcal[i] + dailyStepKcal[i],
      );
    }
  }

  Future<void> _runDeferredBootstrap() async {
    try {
      await SessionAuthGate.ensureFreshAccessToken();
      await syncUserProgramFromServer();
      final uid = state.userId.value;

      // Steps chart first — one range API, independent of heavy weekly-progress.
      // ignore: discarded_futures
      fetchWeeklyStepsChart().catchError((Object e) {
        debugPrint('[HomeController] Weekly steps chart refresh failed: $e');
      });
      if (uid.isNotEmpty) {
        await fetchRoutinesForUser(uid, awaitRefresh: true);
        await _hydrateSelectedRoutineDisplay();
      }

      // Days metadata refresh. We already showed cache/static, so this
      // is purely about updating the disk cache for next launch.
      // ignore: discarded_futures
      _homeService.getDays(protected: false).then((list) {
        if (list.isNotEmpty) state.days.assignAll(list);
      }).catchError((Object e) {
        debugPrint('[HomeController] Days refresh failed: $e');
      });

      // Built-in routines refresh.
      // ignore: discarded_futures
      _routineService.getBasicRoutines().then((list) {
        if (list.isNotEmpty) _applyRoutinesData(list);
      }).catchError((Object e) {
        debugPrint('[HomeController] Routines refresh failed: $e');
      });

      // Yoga catalog — show cache instantly, then refresh.
      final cachedYoga = _yogaService.getCachedYogaMainSync();
      if (cachedYoga.isNotEmpty) {
        _applyYogaCatalog(cachedYoga);
      }
      // ignore: discarded_futures
      _yogaService.getYogaMain().then(_applyYogaCatalog).catchError((Object e) {
        debugPrint('[HomeController] Yoga catalog refresh failed: $e');
      });

      // Weekly stats. fetchWeeklyStats() already guards on isLoggedIn
      // and userId so it's safe to fire and forget here.
      // ignore: discarded_futures
      fetchWeeklyStats().catchError((Object e) {
        debugPrint('[HomeController] Weekly stats refresh failed: $e');
      });
    } catch (e) {
      debugPrint('[HomeController] Deferred bootstrap error: $e');
    }
  }

  void _applyYogaCatalog(List<Map<String, dynamic>> list) {
    if (list.isEmpty) return;
    state.yogaById.clear();
    for (final item in list) {
      final id = item['id'];
      if (id is int) {
        state.yogaById[id] = item;
      }
    }
  }

  /// Pull day_list + selected_routine from API (e.g. org portal program setup).
  /// Also refreshes org membership (B2B member/staff) without logout.
  Future<bool> syncUserProgramFromServer() async {
    await loadUserFromPrefs();
    final userId = state.userId.value;
    if (userId.isEmpty) return false;
    final profile = await _homeService.fetchUserProgramProfile(userId);
    if (profile != null) {
      await applyUserProgramFromServer(profile);
      if (Get.isRegistered<APIClient>()) {
        await OrgMembershipService(Get.find<APIClient>())
            .syncFromUserProfile(profile);
      } else {
        await OrgMembershipPrefs.applyFromUserProfile(profile);
        await OrgMembershipPrefs.refreshPlanNameFromSubscriptionCache();
        SubscriptionController.notifyOrgPlanBadgeChanged();
      }
    }
    if (Get.isRegistered<APIClient>()) {
      final orgId = Globals.sharedPreferences.getInt('org_id');
      final mightBeOrg = OrgMembershipPrefs.isOrgMember ||
          OrgMembershipPrefs.isOrgStaff ||
          (orgId != null && orgId > 0);
      if (mightBeOrg) {
        await OrgMembershipService(Get.find<APIClient>())
            .syncMembershipFromServer();
      }
    }
    if (!ProductUiConfig.hideSubscriptionUi) {
      await SubscriptionController.sync();
    }
    await _loadSelectedRoutineIdFromPrefs();
    await refreshUserDayPrefs();
    await Globals.sharedPreferences.setBool('force_routine_reload', true);
    return profile != null;
  }

  Future<void> refreshAll() async {
    state.isLoading.value = true;
    try {
      await loadUserFromPrefs();
      await syncUserProgramFromServer();
      await refreshUserDayPrefs();
      await _loadSelectedRoutineIdFromPrefs();
      await fetchRoutines(awaitRefresh: true);
      await fetchYogaCatalog(awaitRefresh: true);
      await _hydrateSelectedRoutineDisplay();
      _selectTodayOrFirstPreferred();
    } finally {
      state.isLoading.value = false;
    }
  }

  // ------------- User & Prefs -------------

  Future<void> loadUserFromPrefs() async {
    final name = Globals.sharedPreferences.getString('full_name') ??
        Globals.sharedPreferences.getString('username');
    final uid = Globals.sharedPreferences.getString('user_id') ??
        Globals.sharedPreferences.getString('uid') ??
        Globals.sharedPreferences.getString('userId');
    state.userName.value = (name ?? '').trim();
    state.userId.value = (uid ?? '').trim();
  }

  Future<void> _loadSelectedRoutineIdFromPrefs() async {
    final id = Globals.sharedPreferences.getInt('selected_routine') ??
        Globals.sharedPreferences.getInt('selectedRoutineId') ??
        Globals.sharedPreferences.getInt('selected_routine_id') ??
        0;
    state.selectedRoutineId.value = id;
  }

  Future<void> saveSelectedRoutineToPrefs({
    required int routineId,
    required String routineName,
    String? routineLevel,
    Map<String, dynamic>? routineJson,
  }) async {
    await Globals.sharedPreferences.setInt('selectedRoutineId', routineId);
    await Globals.sharedPreferences.setInt('selected_routine', routineId);
    await Globals.sharedPreferences.setInt('selected_routine_id', routineId);
    await Globals.sharedPreferences
        .setString('selectedRoutineName', routineName);
    if (routineLevel != null) {
      await Globals.sharedPreferences
          .setString('selectedRoutineLevel', routineLevel);
    }
    if (routineJson != null) {
      await Globals.sharedPreferences.setString(
        'selectedRoutineJson',
        jsonEncode(routineJson),
      );
    }
    state.selectedRoutineId.value = routineId;
    state.selectedRoutineName.value = routineName;
    state.selectedRoutineLevel.value = routineLevel ?? '';
    await _refreshRoutineScheduleForSelected(); // update dayPreference + selectedDaysList
  }

  // ------------- User day preferences -------------

  Future<void> refreshUserDayPrefs() async {
    final jsonStr = Globals.sharedPreferences.getString('day_list_json');
    List<int> daysFromPrefs = [];
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final decoded = jsonDecode(jsonStr);
        if (decoded is List) {
          daysFromPrefs = decoded
              .map((e) {
                if (e is int) return e;
                if (e is num) return e.toInt();
                if (e is String) return int.tryParse(e) ?? -1;
                return -1;
              })
              .where((e) => e >= 1 && e <= 7)
              .toList();
        }
      } catch (_) {}
    }
    if (daysFromPrefs.isEmpty) {
      final strList =
          Globals.sharedPreferences.getStringList('day_list') ?? const [];
      daysFromPrefs = strList
          .map((s) => int.tryParse(s) ?? -1)
          .where((e) => e >= 1 && e <= 7)
          .toList();
    }

    final normalized = HomeScreenUtils.normalizeIsoWeekdayList(daysFromPrefs);

    state.userDayPrefs.assignAll(normalized);
    _recomputeRoutinesByDay();
    _coerceSelectedChip();
  }

  Future<void> saveUserDayPrefsToPrefs(List<int> weekdays) async {
    final normalized = HomeScreenUtils.normalizeIsoWeekdayList(weekdays);
    await Globals.sharedPreferences
        .setString('day_list_json', jsonEncode(normalized));
    await Globals.sharedPreferences.setStringList(
      'day_list',
      normalized.map((e) => e.toString()).toList(),
    );
    state.userDayPrefs.assignAll(normalized);
    _recomputeRoutinesByDay();
    _selectTodayOrFirstPreferred();
    await _refreshRoutineScheduleForSelected(); // keep schedule chips in sync
  }

  // ------------- Network catalogs -------------

  /// Fetches the built-in routines list.
  ///
  /// Set [awaitRefresh] = true for explicit user-triggered refreshes
  /// (pull-to-refresh, returning from subscription page, page open) so
  /// any web-side edits to a routine's yoga_metadata are picked up
  /// immediately instead of returning the cached stale snapshot.
  Future<void> fetchRoutines({bool awaitRefresh = false}) async {
    final data = await _routineService.getBasicRoutinesCached(
      awaitRefresh: awaitRefresh,
    );
    _applyRoutinesData(data);
  }

  /// Fetches routines scoped to [userId] via query param so user-created
  /// routines (e.g. routine ID 145) are included alongside built-in ones.
  ///
  /// [awaitRefresh] is forwarded to the built-in fallback when the user
  /// scoped call fails, and forces the built-in service to wait for the
  /// network response instead of returning a stale cached snapshot.
  ///
  /// When [awaitRefresh] is true, the RoutineService in-memory cache for
  /// the user scope is DROPPED before the network call so edits made via
  /// the web admin (adding / removing poses in yoga_metadata) always show
  /// up instantly instead of being hidden by a stale snapshot.
  Future<void> fetchRoutinesForUser(String userId,
      {bool awaitRefresh = false}) async {
    if (userId.isEmpty) {
      await fetchRoutines(awaitRefresh: awaitRefresh);
      return;
    }
    try {
      final data = await _routineService.getBasicRoutinesCached(
        userId: userId,
        awaitRefresh: awaitRefresh,
      );
      if (data.isNotEmpty) {
        _applyRoutinesData(data);
      }
    } catch (e) {
      await fetchRoutines(awaitRefresh: awaitRefresh);
    }
  }

  /// Fetches the master yoga catalog (title / image / MET / plan flags).
  ///
  /// Set [awaitRefresh] = true for explicit user refreshes so poses just
  /// added from the web admin appear right away without waiting for a
  /// background stale-while-revalidate pass.
  Future<void> fetchYogaCatalog({bool awaitRefresh = false}) async {
    final list = await _yogaService.getYogaMainCached(
      awaitRefresh: awaitRefresh,
    );
    _applyYogaCatalog(list);
  }

  Future<void> fetchYogaDashboardData({String? tz}) async {
    final String tz0 =
        (tz != null && tz.isNotEmpty) ? tz : TimezoneUtils.deviceTz();
    final userId = state.userId.value;
    if (userId.isEmpty) return;
    // Skip protected fetches while the user is not logged in. A fenix
    // controller can outlive logout and still hold a stale userId in memory;
    // firing the request would 401 and (without other guards) cascade into a
    // forced redirect to /welcome.
    final bool isLoggedIn =
        Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
    if (!isLoggedIn) return;
    state.loadingDashboard.value = true;
    try {
      final now = DateTime.now();
      final monthKey = "${now.year}-${now.month.toString().padLeft(2, '0')}";
      final res = await _homeService.getYogaMainData(userId: userId, tz: tz0);
      final yogaMetadata = res?['yoga_metadata'] ?? {};
      final monthEntries = yogaMetadata[monthKey] ?? [];
      double totalKcal = 0;
      int totalHoldTime = 0;
      for (var entry in monthEntries) {
        totalKcal += (entry['kcal_burn'] ?? 0) is num ? entry['kcal_burn'] : 0;
        totalHoldTime += (entry['hold_time'] ?? 0) is num
            ? (entry['hold_time'] as num).toInt()
            : 0;
      }
      // Compute weekly (4-week) breakdown for the current month.
      final int daysInMonth = DateTime(now.year, now.month + 1, 0).day;
      final int weekSize = (daysInMonth / 4).ceil();
      final List<double> kcalWeeks = List<double>.filled(4, 0.0);
      final List<int> holdWeeks = List<int>.filled(4, 0);

      for (var entry in monthEntries) {
        int dayOfMonth = 1;
        try {
          if (entry is Map && entry['day'] != null) {
            dayOfMonth = int.tryParse('${entry['day']}') ?? dayOfMonth;
          } else if (entry is Map && entry['date'] != null) {
            final parsed = DateTime.tryParse('${entry['date']}');
            if (parsed != null) dayOfMonth = parsed.day;
          }
        } catch (_) {}
        final idx = ((dayOfMonth - 1) / weekSize).floor().clamp(0, 3);
        final kcal = (entry['kcal_burn'] ?? 0) is num
            ? (entry['kcal_burn'] as num).toDouble()
            : 0.0;
        final hold = (entry['hold_time'] ?? 0) is num
            ? (entry['hold_time'] as num).toInt()
            : 0;
        kcalWeeks[idx] += kcal;
        holdWeeks[idx] += hold;
      }

      // Build week labels like "1-7", or month-based ranges
      final List<String> weekLabelsLocal = List<String>.generate(4, (i) {
        final start = (i * weekSize) + 1;
        final end = ((i + 1) * weekSize) < daysInMonth
            ? ((i + 1) * weekSize)
            : daysInMonth;
        return '$start-$end';
      });
      // For graph: collect last 6 months
      List<double> kcalData = [];
      List<int> holdTimeData = [];
      List<String> labels = [];
      for (int i = 5; i >= 0; i--) {
        final dt = DateTime(now.year, now.month - i, 1);
        final key = "${dt.year}-${dt.month.toString().padLeft(2, '0')}";
        final entries = yogaMetadata[key] ?? [];
        double kcal = 0;
        int hold = 0;
        for (var entry in entries) {
          kcal += (entry['kcal_burn'] ?? 0) is num ? entry['kcal_burn'] : 0;
          hold += (entry['hold_time'] ?? 0) is num
              ? (entry['hold_time'] as num).toInt()
              : 0;
        }
        kcalData.add(kcal);
        holdTimeData.add(hold);
        labels.add("${dt.month}/${dt.year % 100}");
      }
      state.monthlyKcal.value = totalKcal;
      state.monthlyHoldTime.value = totalHoldTime;
      state.monthlyKcalData.assignAll(kcalData);
      state.monthlyHoldTimeData.assignAll(holdTimeData);
      state.monthLabels.assignAll(labels);
      state.weeklyKcalData.assignAll(kcalWeeks);
      state.weeklyHoldTimeData.assignAll(holdWeeks);
      state.weekLabels.assignAll(weekLabelsLocal);
      state.loadingDashboard.value = false;
    } catch (e) {
      state.loadingDashboard.value = false;
    }
  }

  /// Check routine expiry and show notification if needed
  /// Only checks once per controller lifecycle
  Future<void> checkRoutineExpiry(
    BuildContext context, {
    VoidCallback? onExploreRoutines,
  }) async {
    // Only check once per app session
    if (state.hasCheckedExpiry.value) {
      return;
    }

    try {
      // Call the routine expiry service to check and show dialog if needed
      // The service handles all the logic including daily checks and dismissal periods
      final wasShown = await RoutineExpiryService.checkAndNotifyRoutineExpiry(
        context,
        onExploreRoutines: onExploreRoutines,
      );
      debugPrint(
          'HomeController: RoutineExpiryService returned wasShown=$wasShown');

      // Mark as checked to prevent multiple checks in same session
      state.hasCheckedExpiry.value = true;
    } catch (e) {
      // Silently fail, not critical
      state.hasCheckedExpiry.value = true;
    }
  }

  /// Force recheck routine expiry (bypasses session check)
  /// Useful for testing or when user manually wants to check
  Future<void> forceCheckRoutineExpiry(
    BuildContext context, {
    VoidCallback? onExploreRoutines,
  }) async {
    // Reset the session flag
    state.hasCheckedExpiry.value = false;

    try {
      // Use the service's force check which also bypasses time checks
      final wasShown = await RoutineExpiryService.forceCheckRoutineExpiry(
        context,
        onExploreRoutines: onExploreRoutines,
      );
      debugPrint('HomeController: Force check returned wasShown=$wasShown');

      // Mark as checked again
      state.hasCheckedExpiry.value = true;
    } catch (e) {
      debugPrint('HomeController: Error in force check: $e');
      state.hasCheckedExpiry.value = true;
    }
  }

  /// Reset expiry check flag (allows recheck in same session)
  void resetExpiryCheckFlag() {
    state.hasCheckedExpiry.value = false;
  }

  /// Diagnostic: Check current routine expiry status
  void checkRoutineExpiryStatus() {
    final routineJson =
        Globals.sharedPreferences.getString('selectedRoutineJson');

    if (routineJson != null && routineJson.isNotEmpty) {
      try {
        final data = jsonDecode(routineJson) as Map<String, dynamic>;
        final endDate = data['end_date'] ??
            data['endDate'] ??
            data['end_time'] ??
            data['expiry_date'];

        if (endDate != null) {
          final parsed = DateTime.tryParse(endDate.toString());
          if (parsed != null) {}
        } else {}
      } catch (e) {
        debugPrint(' Error parsing: $e');
      }
    }
  }

  Future<void> fetchWeeklyStats({String? tz}) async {
    final String tz0 =
        (tz != null && tz.isNotEmpty) ? tz : TimezoneUtils.deviceTz();

    final bool isLoggedIn =
        Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
    if (!isLoggedIn) {
      return;
    }

    await SessionAuthGate.ensureFreshAccessToken();

    if (state.userId.value.isEmpty) {
      await loadUserFromPrefs();
    }
    final statsUserId = _resolveStatsUserId();

    state.isLoadingWeeklyStats.value = true;

    final now = DateTime.now();
    final startDate = _currentWeekStartDate();
    _assignWeekDates(startDate);

    try {
      HomeWeeklyProgressBundle? progressBundle;
      Map<String, dynamic> yogaMetadata = {};

      final unified = await _homeService.getHomeWeeklyProgress(
        tz: tz0,
        weekStart: startDate,
      );
      if (unified != null) {
        progressBundle =
            HomeWeeklyProgressHelper.fromApiResponse(unified, startDate);
        yogaMetadata =
            Map<String, dynamic>.from(unified['yoga_metadata'] as Map? ?? {});
      } else if (statsUserId.isNotEmpty) {
        final res =
            await _homeService.getYogaMainData(userId: statsUserId, tz: tz0);
        if (res == null) {
          _resetFourWeeksData();
          await _publishWeeklyStatsWithSteps(
            startDate: startDate,
            dailyYogaKcal: List<double>.filled(7, 0),
            dailyHoldTime: List<int>.filled(7, 0),
            yogaTotalKcal: 0,
            yogaTotalHold: 0,
            progressBundle: null,
          );
          return;
        }
        yogaMetadata = Map<String, dynamic>.from(
          res['yoga_metadata'] as Map? ?? {},
        );
      } else {
        _resetFourWeeksData();
        await _publishWeeklyStatsWithSteps(
          startDate: startDate,
          dailyYogaKcal: List<double>.filled(7, 0),
          dailyHoldTime: List<int>.filled(7, 0),
          yogaTotalKcal: 0,
          yogaTotalHold: 0,
          progressBundle: null,
        );
        return;
      }

      double totalKcal = 0;
      int totalHoldTime = 0;

      // Initialize daily data for current week (Mon-Sun)
      List<double> dailyYogaKcal = [0, 0, 0, 0, 0, 0, 0];
      List<int> dailyHoldTime = [0, 0, 0, 0, 0, 0, 0];

      // Initialize 4-week data (current week + 3 previous weeks)
      List<Map<String, dynamic>> fourWeeks = [];
      for (int weekOffset = 3; weekOffset >= 0; weekOffset--) {
        fourWeeks.add({
          'week': 'Week ${4 - weekOffset}',
          'dates': _getWeekRangeForOffset(weekOffset),
          'kcal': 0.0,
          'holdTime': 0,
        });
      }

      // Iterate through all dates in metadata
      for (var dateKey in yogaMetadata.keys) {
        try {
          DateTime? entryDate;
          final entries = yogaMetadata[dateKey];

          // Handle different date key formats
          if (dateKey.toString().contains('-')) {
            final parts = dateKey.toString().split('-');
            if (parts.length == 3) {
              // Daily format: YYYY-MM-DD
              entryDate = DateTime.tryParse(dateKey.toString());
            } else if (parts.length == 2) {
              // Monthly format: YYYY-MM (need to check each entry's date)
              if (entries is List) {
                for (var entry in entries) {
                  if (entry is Map) {
                    DateTime? activityDate;
                    // Try to extract date from entry
                    if (entry['date'] != null) {
                      activityDate =
                          DateTime.tryParse(entry['date'].toString());
                    } else if (entry['timestamp'] != null) {
                      activityDate =
                          DateTime.tryParse(entry['timestamp'].toString());
                    }

                    if (activityDate != null) {
                      final kcal =
                          (entry['kcal_burn'] ?? entry['calories'] ?? 0);
                      final hold = (entry['hold_time'] ?? 0);
                      final kcalVal = kcal is num ? kcal.toDouble() : 0.0;
                      final holdVal = hold is num ? hold.toInt() : 0;

                      // Add to current week if within range
                      if (activityDate.isAfter(
                              startDate.subtract(const Duration(days: 1))) &&
                          activityDate
                              .isBefore(now.add(const Duration(days: 1)))) {
                        totalKcal += kcalVal;
                        totalHoldTime += holdVal;

                        // Add to daily data (Mon=0, Sun=6)
                        final dayIndex = activityDate.weekday - 1;
                        if (dayIndex >= 0 && dayIndex < 7) {
                          dailyYogaKcal[dayIndex] += kcalVal;
                          dailyHoldTime[dayIndex] += holdVal;
                        }
                      }

                      // Add to 4-week data
                      _addToFourWeeksData(
                          fourWeeks, activityDate, kcalVal, holdVal, startDate);
                    }
                  }
                }
              }
              continue;
            }
          }

          // For daily format (YYYY-MM-DD), check if date is in current week or last 4 weeks
          if (entryDate != null) {
            double dayKcal = 0;
            int dayHoldTime = 0;

            if (entries is List) {
              for (var entry in entries) {
                if (entry is Map) {
                  final kcal = (entry['kcal_burn'] ?? entry['calories'] ?? 0);
                  final hold = (entry['hold_time'] ?? 0);
                  dayKcal += kcal is num ? kcal.toDouble() : 0.0;
                  dayHoldTime += hold is num ? hold.toInt() : 0;
                }
              }
            } else if (entries is Map) {
              final kcal = (entries['kcal_burn'] ?? entries['calories'] ?? 0);
              final hold = (entries['hold_time'] ?? 0);
              dayKcal += kcal is num ? kcal.toDouble() : 0.0;
              dayHoldTime += hold is num ? hold.toInt() : 0;
            }

            // Add to current week totals and daily data
            if (entryDate
                    .isAfter(startDate.subtract(const Duration(days: 1))) &&
                entryDate.isBefore(now.add(const Duration(days: 1)))) {
              totalKcal += dayKcal;
              totalHoldTime += dayHoldTime;

              // Add to daily data (Mon=0, Sun=6)
              final dayIndex = entryDate.weekday - 1;
              if (dayIndex >= 0 && dayIndex < 7) {
                dailyYogaKcal[dayIndex] += dayKcal;
                dailyHoldTime[dayIndex] += dayHoldTime;
              }
            }

            // Add to 4-week data
            _addToFourWeeksData(
                fourWeeks, entryDate, dayKcal, dayHoldTime, startDate);
          }
        } catch (e) {
          // Skip invalid date entries
        }
      }

      state.fourWeeksData.value = fourWeeks;
      await _publishWeeklyStatsWithSteps(
        startDate: startDate,
        dailyYogaKcal: dailyYogaKcal,
        dailyHoldTime: dailyHoldTime,
        yogaTotalKcal: totalKcal,
        yogaTotalHold: totalHoldTime,
        progressBundle: progressBundle,
      );
    } catch (e) {
      debugPrint('[HomeController] fetchWeeklyStats error: $e');
      _resetFourWeeksData();
      await _publishWeeklyStatsWithSteps(
        startDate: startDate,
        dailyYogaKcal: List<double>.filled(7, 0),
        dailyHoldTime: List<int>.filled(7, 0),
        yogaTotalKcal: 0,
        yogaTotalHold: 0,
        progressBundle: null,
      );
    } finally {
      state.isLoadingWeeklyStats.value = false;
    }
  }

  String _resolveStatsUserId() {
    final fromState = state.userId.value.trim();
    if (fromState.isNotEmpty) return fromState;
    return Globals.sharedPreferences.getString('user_id')?.trim() ??
        Globals.sharedPreferences.getString('email')?.trim() ??
        '';
  }

  Future<void> _publishWeeklyStatsWithSteps({
    required DateTime startDate,
    required List<double> dailyYogaKcal,
    required List<int> dailyHoldTime,
    required double yogaTotalKcal,
    required int yogaTotalHold,
    HomeWeeklyProgressBundle? progressBundle,
  }) async {
    final statsUserId = _resolveStatsUserId();
    final dailySteps = List<int>.filled(7, 0);
    final dailyStepKcal = List<double>.filled(7, 0);
    final dailyMeditationSeconds = List<int>.filled(7, 0);

    double stepWeekKcal;
    int meditationWeekSeconds;

    if (progressBundle != null) {
      for (var i = 0; i < 7; i++) {
        final bundleSteps = progressBundle.dailySteps[i];
        final bundleKcal = progressBundle.dailyStepKcal[i];
        final chartSteps = state.dailyStepsData.length > i
            ? state.dailyStepsData[i]
            : 0;
        final chartKcal = state.dailyStepKcalData.length > i
            ? state.dailyStepKcalData[i]
            : 0.0;
        dailySteps[i] =
            bundleSteps > chartSteps ? bundleSteps : chartSteps;
        dailyStepKcal[i] = bundleKcal > chartKcal ? bundleKcal : chartKcal;
        dailyMeditationSeconds[i] = progressBundle.dailyMeditationSeconds[i];
      }
      WeeklyStepStatsHelper.overlayLocalTodaySteps(
        dailySteps: dailySteps,
        dailyStepKcal: dailyStepKcal,
        weekStart: startDate,
      );
      stepWeekKcal = WeeklyStepStatsHelper.sumStepKcal(dailyStepKcal);
      meditationWeekSeconds = progressBundle.meditationWeekSeconds;
      await WeeklyMeditationStatsHelper.mergeInProgressSession(
        dailyMeditationSeconds,
        startDate,
      );
      var medSum = 0;
      for (final s in dailyMeditationSeconds) {
        medSum += s;
      }
      if (medSum > 0) meditationWeekSeconds = medSum;
    } else {
      if (_weeklyStepsChartMatchesWeek(startDate)) {
        for (var i = 0; i < 7; i++) {
          dailySteps[i] = state.dailyStepsData.length > i
              ? state.dailyStepsData[i]
              : 0;
          dailyStepKcal[i] = state.dailyStepKcalData.length > i
              ? state.dailyStepKcalData[i]
              : 0.0;
        }
        stepWeekKcal = WeeklyStepStatsHelper.sumStepKcal(dailyStepKcal);
      } else {
        stepWeekKcal = await WeeklyStepStatsHelper.loadWeekStepBreakdown(
          userId: statsUserId,
          weekStart: startDate,
          dailySteps: dailySteps,
          dailyStepKcal: dailyStepKcal,
        );
      }
      meditationWeekSeconds =
          await WeeklyMeditationStatsHelper.loadWeekMeditationBreakdown(
        weekStart: startDate,
        dailySeconds: dailyMeditationSeconds,
      );
    }

    final combinedKcal = List<double>.generate(
      7,
      (i) => dailyYogaKcal[i] + dailyStepKcal[i],
    );

    state.dailyYogaKcalData.value = List<double>.from(dailyYogaKcal);
    state.dailyStepKcalData.value = dailyStepKcal;
    state.dailyStepsData.value = dailySteps;
    state.dailyMeditationSecondsData.value =
        List<int>.from(dailyMeditationSeconds);
    state.dailyKcalData.value = combinedKcal;
    state.dailyHoldTimeData.value = List<int>.from(dailyHoldTime);
    state.weeklyYogaKcalBurn.value = yogaTotalKcal;
    state.weeklyKcalBurn.value = yogaTotalKcal + stepWeekKcal;
    state.weeklyHoldTime.value = yogaTotalHold;
    state.weeklyMeditationSeconds.value = meditationWeekSeconds;
    state.weeklyStepsTotal.value =
        dailySteps.fold<int>(0, (sum, n) => sum + n);
  }

  void _addToFourWeeksData(
      List<Map<String, dynamic>> fourWeeks,
      DateTime activityDate,
      double kcal,
      int holdTime,
      DateTime currentWeekStart) {
    final normalizedActivity =
        DateTime(activityDate.year, activityDate.month, activityDate.day);
    final normalizedWeekStart = DateTime(
        currentWeekStart.year, currentWeekStart.month, currentWeekStart.day);
    final currentWeekEnd = normalizedWeekStart.add(const Duration(days: 6));

    if (normalizedActivity.isAtSameMomentAs(normalizedWeekStart) ||
        (normalizedActivity.isAfter(normalizedWeekStart) &&
            normalizedActivity
                .isBefore(currentWeekEnd.add(const Duration(days: 1))))) {
      fourWeeks[3]['kcal'] = (fourWeeks[3]['kcal'] as double) + kcal;
      fourWeeks[3]['holdTime'] = (fourWeeks[3]['holdTime'] as int) + holdTime;
      return;
    }

    final daysDiff = normalizedWeekStart.difference(normalizedActivity).inDays;

    if (daysDiff >= 1 && daysDiff <= 7) {
      fourWeeks[2]['kcal'] = (fourWeeks[2]['kcal'] as double) + kcal;
      fourWeeks[2]['holdTime'] = (fourWeeks[2]['holdTime'] as int) + holdTime;
    } else if (daysDiff >= 8 && daysDiff <= 14) {
      fourWeeks[1]['kcal'] = (fourWeeks[1]['kcal'] as double) + kcal;
      fourWeeks[1]['holdTime'] = (fourWeeks[1]['holdTime'] as int) + holdTime;
    } else if (daysDiff >= 15 && daysDiff <= 21) {
      fourWeeks[0]['kcal'] = (fourWeeks[0]['kcal'] as double) + kcal;
      fourWeeks[0]['holdTime'] = (fourWeeks[0]['holdTime'] as int) + holdTime;
    } else {}
  }

  String _getWeekRangeForOffset(int weeksAgo) {
    final now = DateTime.now();
    final targetWeekStart = now.subtract(
      Duration(days: now.weekday - 1 + (weeksAgo * 7)),
    );
    final targetWeekEnd = targetWeekStart.add(const Duration(days: 6));
    return '${targetWeekStart.day}/${targetWeekStart.month} - ${targetWeekEnd.day}/${targetWeekEnd.month}';
  }

  void _resetFourWeeksData() {
    state.fourWeeksData.value = [
      {
        'week': 'Week 1',
        'dates': _getWeekRangeForOffset(3),
        'kcal': 0.0,
        'holdTime': 0
      },
      {
        'week': 'Week 2',
        'dates': _getWeekRangeForOffset(2),
        'kcal': 0.0,
        'holdTime': 0
      },
      {
        'week': 'Week 3',
        'dates': _getWeekRangeForOffset(1),
        'kcal': 0.0,
        'holdTime': 0
      },
      {
        'week': 'Week 4',
        'dates': _getWeekRangeForOffset(0),
        'kcal': 0.0,
        'holdTime': 0
      },
    ];
  }

  // ------------- Mapping helpers -------------

  String _normalizeDayKey(String key) =>
      key.replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();

  int _countMetaSlots(Map<String, dynamic> normalizedMeta) {
    int n = 0;
    while (true) {
      final k = _normalizeDayKey('day ${n + 1}');
      if (!normalizedMeta.containsKey(k) || normalizedMeta[k] is! List) break;
      n++;
    }
    return n;
  }

  List<int> _effectiveRoutineDays(
    Map<String, dynamic> routine,
    Map<String, dynamic> normalizedMeta, {
    required int metaCount,
  }) {
    return HomeScreenUtils.scheduleWeekdaysForRoutine(
      routine,
      metaSlotCount: metaCount,
      userPrefs: state.userDayPrefs,
    );
  }

  void _recomputeRoutinesByDay() {
    state.routinesByDayId.clear();

    if (state.routines.isEmpty) return;

    for (final r in state.routines) {
      final routineName = r['routine_yoga_name'] ?? 'Unknown';
      final routineId = r['routine_yoga_id'] ?? 'N/A';
      debugPrint('\n Processing routine: $routineName (ID: $routineId)');

      final meta = r['yoga_metadata'];
      if (meta is! Map) {
        debugPrint('    No metadata - skipping');
        continue;
      }

      final normalized = <String, dynamic>{};
      meta.forEach((k, v) => normalized[_normalizeDayKey('$k')] = v);

      // Debug: Show what's in the metadata
      debugPrint('    Metadata contents:');
      normalized.forEach((key, value) {
        if (value is List) {
          debugPrint('      $key: ${value.length} item(s)');
        }
      });

      final metaCount = _countMetaSlots(normalized);
      if (metaCount == 0) {
        continue;
      }

      final mappingDays =
          _effectiveRoutineDays(r, normalized, metaCount: metaCount);
      if (mappingDays.isEmpty) {
        continue;
      }

      final slotCount = mappingDays.length < metaCount
          ? mappingDays.length
          : metaCount;

      for (int i = 0; i < slotCount; i++) {
        final dayKey = _normalizeDayKey('day ${i + 1}');
        final weekdayId = mappingDays[i];

        final raw = normalized[dayKey];
        final entries = raw is List
            ? List<Map<String, dynamic>>.from(raw.whereType<Map>())
            : const <Map<String, dynamic>>[];

        final weekdayName =
            ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekdayId];
        debugPrint(
            '   ➡️  $dayKey (${entries.length} yoga${entries.length != 1 ? 's' : ''}) → $weekdayName (weekday $weekdayId)');

        final composite = {
          'routine': r,
          'entries': entries,
          'mapped_day': weekdayId,
          'day_key': 'day ${i + 1}',
        };

        state.routinesByDayId
            .putIfAbsent(weekdayId, () => <Map<String, dynamic>>[]);
        state.routinesByDayId[weekdayId]!.add(composite);
      }
    }
  }

  // Reverse: given ISO weekday (1..7) and a routine, return "day N" or null
  String? dayKeyForWeekday(Map<String, dynamic> routine, int weekday) {
    final meta = routine['yoga_metadata'];
    if (meta is! Map) return null;

    final normalized = <String, dynamic>{};
    meta.forEach((k, v) => normalized[_normalizeDayKey('$k')] = v);

    final metaCount = _countMetaSlots(normalized);
    if (metaCount == 0) return null;

    final mappingDays =
        _effectiveRoutineDays(routine, normalized, metaCount: metaCount);
    final idx = mappingDays.indexOf(weekday);
    if (idx < 0) return null;
    return 'day ${idx + 1}';
  }

  /// Maps ISO weekday to [yoga_metadata] slot key; null if this weekday has no session.
  String? dayKeyFromIsoWithSchedule(int isoWeekday) {
    if (state.selectedDaysList.isEmpty) {
      return null;
    }
    final idx = state.selectedDaysList.indexOf(isoWeekday);
    if (idx == -1) return null;
    return 'day ${idx + 1}';
  }

  // ------------- UI helpers -------------

  void selectDay(int weekdayId) {
    state.selectedDay.value = weekdayId;
  }

  /// Public method to reset day selection to current day or first preferred
  /// Call this when navigating to home screen or app resumes
  void resetToCurrentDay() {
    _selectTodayOrFirstPreferred();
  }

  void _selectTodayOrFirstPreferred() {
    final today = DateTime.now().weekday;
    if (state.userDayPrefs.contains(today)) {
      state.selectedDay.value = today;
      return;
    }
    final dayIds = state.days
        .map((d) =>
            d['id'] is int ? d['id'] as int : int.tryParse('${d['id']}') ?? -1)
        .where((id) => id > 0)
        .toSet();
    for (final pref in state.userDayPrefs) {
      if (dayIds.contains(pref)) {
        state.selectedDay.value = pref;
        return;
      }
    }
    state.selectedDay.value = dayIds.isNotEmpty ? dayIds.first : 0;
  }

  void _coerceSelectedChip() {
    if (state.userDayPrefs.isEmpty) {
      state.selectedDay.value = 0;
      return;
    }
    if (!state.userDayPrefs.contains(state.selectedDay.value)) {
      state.selectedDay.value = state.userDayPrefs.first;
    }
  }

  List<Map<String, dynamic>> get preferredDays {
    final set = state.userDayPrefs.toSet();
    return state.days.where((d) {
      final id =
          d['id'] is int ? d['id'] as int : int.tryParse('${d['id']}') ?? -1;
      return set.contains(id);
    }).toList();
  }

  List<Map<String, dynamic>> routinesForDay(int weekdayId) {
    final result =
        state.routinesByDayId[weekdayId] ?? const <Map<String, dynamic>>[];
    final weekdayName =
        ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekdayId];
    debugPrint(
        '🔍 routinesForDay($weekdayName/$weekdayId): Found ${result.length} routine(s)');
    for (var i = 0; i < result.length; i++) {
      final entries = result[i]['entries'] as List? ?? [];
      final dayKey = result[i]['day_key'] ?? 'unknown';
      debugPrint('   [$i] $dayKey with ${entries.length} yoga(s)');
    }
    return result;
  }

  // ------------- Yoga helpers -------------

  String expandYogaTitle(String raw) {
    final t = raw.replaceAll('_', ' ').trim();
    final parts = raw.split('_');
    if (parts.length >= 2) {
      final left = parts.first.replaceAll('_', ' ').trim();
      final right = parts.sublist(1).join('_').replaceAll('_', ' ').trim();
      return '$left ($right)';
    }
    return t;
  }

  String yogaName(int yogaId) {
    final m = state.yogaById[yogaId];
    if (m == null) return 'Yoga #$yogaId';
    final title = '${m['title'] ?? ''}';
    if (title.isEmpty) return 'Yoga #$yogaId';
    return expandYogaTitle(title);
  }

  double? yogaMet(int yogaId) {
    final m = state.yogaById[yogaId];
    if (m == null) return null;
    final mv = m['met_value'];
    if (mv is num) return mv.toDouble();
    return double.tryParse('$mv');
  }

  String? get selectedDayName {
    final id = state.selectedDay.value;
    for (final d in state.days) {
      final intId =
          d['id'] is int ? d['id'] as int : int.tryParse('${d['id']}') ?? -1;
      if (intId == id) return '${d['day_name'] ?? ''}';
    }
    return null;
  }

  String? get selectedDayShortName {
    final id = state.selectedDay.value;
    for (final d in state.days) {
      final intId =
          d['id'] is int ? d['id'] as int : int.tryParse('${d['id']}') ?? -1;
      if (intId == id) return '${d['short_name'] ?? ''}';
    }
    return null;
  }

  // ------------- Selected routine display hydration -------------

  /// Ensures [state.routineById] + [state.selectedDaysList] are ready for the
  /// yoga tab (prefs snapshot first, then network if needed).
  Future<void> ensureSelectedRoutineReady({bool awaitRefresh = false}) async {
    await loadUserFromPrefs();
    await _loadSelectedRoutineIdFromPrefs();
    _mergeSelectedRoutineSnapshotFromPrefs();
    await refreshUserDayPrefs();

    final rid = state.selectedRoutineId.value;
    if (rid <= 0) return;

    if (state.routineById[rid] == null || awaitRefresh) {
      final uid = state.userId.value;
      if (uid.isNotEmpty) {
        await fetchRoutinesForUser(uid, awaitRefresh: awaitRefresh);
      } else {
        await fetchRoutines(awaitRefresh: awaitRefresh);
      }
    }

    _mergeSelectedRoutineSnapshotFromPrefs();
    await _refreshRoutineScheduleForSelected();
  }

  void _mergeSelectedRoutineSnapshotFromPrefs() {
    var rid = state.selectedRoutineId.value;
    if (rid <= 0) {
      rid = Globals.sharedPreferences.getInt('selected_routine') ??
          Globals.sharedPreferences.getInt('selectedRoutineId') ??
          Globals.sharedPreferences.getInt('selected_routine_id') ??
          0;
      if (rid > 0) {
        state.selectedRoutineId.value = rid;
      }
    }
    if (rid <= 0) return;
    if (state.routineById[rid] != null) return;

    final jsonStr =
        Globals.sharedPreferences.getString('selectedRoutineJson');
    if (jsonStr == null || jsonStr.isEmpty) return;

    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is! Map) return;
      final map = HomeScreenUtils.deepCloneJsonMap(
        Map<String, dynamic>.from(decoded),
      );
      final rawId = map['routine_yoga_id'] ?? map['id'] ?? map['routine_id'];
      final id = rawId is int ? rawId : int.tryParse('$rawId');
      if (id != null && id != rid) return;

      map['routine_yoga_id'] = rid;
      map['id'] = rid;
      state.routineById[rid] = map;

      final exists = state.routines.any((r) {
        final raw = r['routine_yoga_id'] ?? r['id'] ?? r['routine_id'];
        final other = raw is int ? raw : int.tryParse('$raw');
        return other == rid;
      });
      if (!exists) {
        state.routines.add(map);
      }
    } catch (e) {
      debugPrint('HomeController: selectedRoutineJson merge failed: $e');
    }
  }

  /// First [yoga_metadata] slot that has at least one pose.
  String? firstNonEmptyDayKey(Map<String, dynamic> routine) {
    final meta = routine['yoga_metadata'];
    if (meta is! Map) return null;
    final normalized = <String, dynamic>{};
    meta.forEach((k, v) => normalized[_normalizeDayKey('$k')] = v);
    final count = _countMetaSlots(normalized);
    for (var i = 1; i <= count; i++) {
      final key = _normalizeDayKey('day $i');
      final raw = normalized[key];
      if (raw is List && raw.isNotEmpty) return 'day $i';
    }
    return null;
  }

  Future<void> _hydrateSelectedRoutineDisplay() async {
    state.loadingPrefs.value = true;

    try {
      _mergeSelectedRoutineSnapshotFromPrefs();
      // Name/level from prefs JSON if present
      String? name = Globals.sharedPreferences.getString('selectedRoutineName');
      String? level =
          Globals.sharedPreferences.getString('selectedRoutineLevel');
      final jsonStr =
          Globals.sharedPreferences.getString('selectedRoutineJson');

      if (jsonStr != null && jsonStr.isNotEmpty) {
        try {
          final map = jsonDecode(jsonStr) as Map<String, dynamic>;
          name ??= _extractFieldFromJson(map, [
            'routine_yoga_name',
            'name',
            'routine_name',
            'routineName',
            'title',
          ]);
          level ??= _extractFieldFromJson(map, [
            'difficulty_level',
            'difficulty',
            'level',
            'routine_level',
          ]);
        } catch (_) {}
      }

      state.selectedRoutineName.value = name ?? '';
      state.selectedRoutineLevel.value = level ?? '';

      await _refreshRoutineScheduleForSelected();
    } finally {
      state.loadingPrefs.value = false;
    }
  }

  String? _extractFieldFromJson(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      final v = map[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    if (map.containsKey('data') && map['data'] is Map<String, dynamic>) {
      return _extractFieldFromJson(map['data'] as Map<String, dynamic>, keys);
    }
    return null;
  }

  Future<void> _refreshRoutineScheduleForSelected() async {
    final rid = state.selectedRoutineId.value;
    if (rid <= 0) {
      state.dayPreference.value = '';
      state.selectedDaysList.clear();
      return;
    }

    final matched = state.routineById[rid];
    if (matched == null) {
      // will hydrate after fetchRoutines next time
      state.dayPreference.value = '';
      state.selectedDaysList.clear();
      return;
    }

    final prefRaw = matched['day_preference'] ?? matched['dayPreference'];
    final pref = (prefRaw is String) ? prefRaw.toLowerCase().trim() : '';

    final normalized = <String, dynamic>{};
    final meta = matched['yoga_metadata'];
    if (meta is Map) {
      meta.forEach((k, v) => normalized[_normalizeDayKey('$k')] = v);
    }
    final metaCount = _countMetaSlots(normalized);

    final mappingDays = HomeScreenUtils.scheduleWeekdaysForRoutine(
      matched,
      metaSlotCount: metaCount,
      userPrefs: state.userDayPrefs,
    );

    state.dayPreference.value = pref;
    state.selectedDaysList.assignAll(mappingDays);
    _recomputeRoutinesByDay();
  }

  /// Push an updated routine row into memory + prefs after custom-routine edit.
  Future<void> applySelectedRoutineSnapshot({
    required int routineId,
    required Map<String, dynamic> routineJson,
    required List<int> dayPrefs,
  }) async {
    final sortedDays = HomeScreenUtils.normalizeIsoWeekdayList(dayPrefs);
    final row = HomeScreenUtils.deepCloneJsonMap(routineJson);
    row['routine_yoga_id'] = routineId;
    row['id'] = routineId;
    row['days_list'] = sortedDays;
    row['daysList'] = sortedDays;
    row['day_preference'] = 'selected';

    state.routineById[routineId] = row;
    final idx = state.routines.indexWhere((r) {
      final raw = r['routine_yoga_id'] ?? r['id'] ?? r['routine_id'];
      final rid = raw is int ? raw : int.tryParse('$raw');
      return rid == routineId;
    });
    if (idx >= 0) {
      state.routines[idx] = row;
    } else {
      state.routines.add(row);
    }

    await saveUserDayPrefsToPrefs(sortedDays);
    state.progressRefreshTrigger.value++;
  }

  // ------------- Progress Refresh Trigger -------------

  DateTime? _lastHomeDashboardRefresh;

  /// Refreshes rings (calories, meditation, steps) when the home tab is shown
  /// or after yoga/meditation sessions complete.
  Future<void> refreshOnHomeVisible({bool force = false}) async {
    final now = DateTime.now();
    if (!force &&
        _lastHomeDashboardRefresh != null &&
        now.difference(_lastHomeDashboardRefresh!) <
            const Duration(milliseconds: 800)) {
      return;
    }
    _lastHomeDashboardRefresh = now;

    state.progressRefreshTrigger.value++;
    await fetchWeeklyStats();
  }

  /// Triggers a reactive refresh of the progress data in the home screen.
  Future<void> triggerProgressRefresh() async {
    await refreshOnHomeVisible(force: true);
  }
}
