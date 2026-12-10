// ignore_for_file: unused_field, unused_element, deprecated_member_use, use_super_parameters, use_build_context_synchronously, unnecessary_brace_in_string_interps, unnecessary_string_interpolations

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../app/core/config/env_config.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/config/product_ui_config.dart';
import '../../../styles/themes/app_colors.dart';
import 'routine_selection_page.dart';
import '../../subscription/controller/subscription_controller.dart';
import '../controller/home_controller.dart';
import '../service/routine_service.dart';
import '../widgets/dashboard/dashboard.dart';
import 'helpers/home_screen_theme.dart';
import '../../../widgets/common_widgets/exit_confirmation_dialog.dart';
import '../controller/routinedetail_controller.dart';
import 'helpers/home_routine_detail_opener.dart';
import 'helpers/home_share_preview_opener.dart';
import 'helpers/home_screen_utils.dart';
import '../../../app/core/org/org_membership_prefs.dart';
import '../../../app/core/shell/home_shell_controller.dart';
import '../../../widgets/custom_appbar.dart';
import '../../yoga/bindings/yoga_bindings.dart';

final String routinesEndpoint = '${EnvConfig.baseUrl}/yoga-routines/basic';
final String yogaDetailsEndpoint = '${EnvConfig.baseUrl}/yoga_main';

// ignore: must_be_immutable
class HomePage extends StatelessWidget with WidgetsBindingObserver {
  HomePage({Key? key}) : super(key: key);
  String? _userName;
  String? _userId;

  int? _selectedRoutineId;
  String? _selectedRoutineName;
  String? _selectedRoutineLevel;
  bool _loadingPrefs = true;

  String? _dayPreference;
  List<int> _selectedDaysList = [];
  bool _isLoadingRoutineSchedule = false;

  bool _isPageVisible = true;
  bool _hasInitialized = false;
  bool _initialized = false;
  final RxInt _refreshTick = 0.obs;
  DateTime? _lastRefreshTime;

  bool get mounted => true;
  void setState(VoidCallback fn) {
    fn();
    _refreshTick.value++;
  }

  Future<void> _loadSelectedRoutine() async {
    final id = Globals.sharedPreferences.getInt('selected_routine') ??
        Globals.sharedPreferences.getInt('selectedRoutineId') ??
        Globals.sharedPreferences.getInt('selected_routine_id');

    String? name = Globals.sharedPreferences.getString('selectedRoutineName');
    String? level = Globals.sharedPreferences.getString('selectedRoutineLevel');

    final jsonStr = Globals.sharedPreferences.getString('selectedRoutineJson');
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        if (name == null || name.isEmpty) {
          name = HomeScreenUtils.extractFieldFromJson(map, [
            'routine_yoga_name',
            'name',
            'routine_name',
            'routineName',
            'title',
          ]);
        }
        if (level == null || level.isEmpty) {
          level = HomeScreenUtils.extractFieldFromJson(map, [
            'difficulty_level',
            'difficulty',
            'level',
            'routine_level',
          ]);
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _selectedRoutineId = id;
      _selectedRoutineName = name;
      _selectedRoutineLevel = level;
      _loadingPrefs = false;
    });

    if (Get.isRegistered<HomeController>()) {
      final controller = Get.find<HomeController>();
      controller.state.selectedRoutineId.value = id ?? 0;
      controller.state.selectedRoutineName.value = name ?? '';
      controller.state.selectedRoutineLevel.value = level ?? '';
    }

    await _refreshRoutineScheduleFromApi();
  }

  Future<void> _loadUser() async {
    final name = Globals.sharedPreferences.getString('full_name') ??
        Globals.sharedPreferences.getString('username');
    final uid = Globals.sharedPreferences.getString('user_id') ??
        Globals.sharedPreferences.getString('uid') ??
        Globals.sharedPreferences.getString('userId');

    if (!mounted) return;
    setState(() {
      _userName = name?.trim();
      _userId = uid?.trim();
    });
  }

  Future<List<int>> _readUserDayPrefs() async {
    final jsonStr = Globals.sharedPreferences.getString('day_list_json');
    List<int> days = [];
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final decoded = jsonDecode(jsonStr);
        if (decoded is List) {
          days = decoded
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
    if (days.isEmpty) {
      final strList =
          Globals.sharedPreferences.getStringList('day_list') ?? const [];
      days = strList
          .map((s) => int.tryParse(s) ?? -1)
          .where((e) => e >= 1 && e <= 7)
          .toList();
    }
    return days;
  }

  Map<String, dynamic>? _readSelectedRoutineSnapshot(int selectedRoutineId) {
    final jsonStr = Globals.sharedPreferences.getString('selectedRoutineJson');
    if (jsonStr == null || jsonStr.isEmpty) return null;

    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      final rawId = map['routine_yoga_id'] ?? map['id'] ?? map['routine_id'];
      final id = rawId is int ? rawId : int.tryParse('${rawId ?? ''}');
      if (id != selectedRoutineId) return null;
      return map;
    } catch (e) {
      debugPrint('[HomePage] Failed to read selected routine snapshot: $e');
      return null;
    }
  }

  Future<void> _openRoutineModal(BuildContext context,
      {required bool allowWhenSelected}) async {
    if (OrgMembershipPrefs.lockMemberProgram) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Routine and workout days are managed by your organisation.',
          ),
        ),
      );
      return;
    }
    // Store current routine ID and day preferences before opening modal
    final int? routineIdBefore =
        Globals.sharedPreferences.getInt('selected_routine') ??
            Globals.sharedPreferences.getInt('selectedRoutineId') ??
            Globals.sharedPreferences.getInt('selected_routine_id');

    final List<int> dayPrefsBefore = await _readUserDayPrefs();

    final bool? changed = await RoutineSelectionPage.open(
      context,
      allowWhenSelected: allowWhenSelected,
    );

    // Check if routine actually changed by comparing IDs
    final int? routineIdAfter =
        Globals.sharedPreferences.getInt('selected_routine') ??
            Globals.sharedPreferences.getInt('selectedRoutineId') ??
            Globals.sharedPreferences.getInt('selected_routine_id');

    // Check if day preferences changed
    final List<int> dayPrefsAfter = await _readUserDayPrefs();
    final bool dayPrefsChanged =
        dayPrefsBefore.length != dayPrefsAfter.length ||
            !dayPrefsBefore.every((day) => dayPrefsAfter.contains(day));

    final bool routineChanged =
        changed == true || routineIdBefore != routineIdAfter;

    // Reload if routine changed OR if day preferences changed while routine is selected
    if (routineChanged ||
        (dayPrefsChanged && routineIdAfter != null && routineIdAfter > 0)) {
      // Clear cache to force reload of new routine
      _lastLoadedRoutineId = null;
      _lastLoadTime = null;

      await HomeController.to.refreshUserDayPrefs();
      setState(() => _loadingPrefs = true);

      // Load the selected routine (this will set _dayPreference and _selectedDaysList)
      await _loadSelectedRoutine();

      // Force UI update to reflect changes
      if (mounted) {
        final prefName =
            Globals.sharedPreferences.getString('selectedRoutineName');
        final prefLevel =
            Globals.sharedPreferences.getString('selectedRoutineLevel');
        setState(() {
          _selectedRoutineId = routineIdAfter;
          _selectedRoutineName = routineIdAfter != null
              ? ((prefName != null && prefName.isNotEmpty)
                  ? prefName
                  : _selectedRoutineName)
              : null;
          _selectedRoutineLevel = routineIdAfter != null
              ? ((prefLevel != null && prefLevel.isNotEmpty)
                  ? prefLevel
                  : _selectedRoutineLevel)
              : null;
          // DON'T reset _dayPreference and _selectedDaysList here - they were just set by _loadSelectedRoutine!
        });
      }

      // If routine was cleared, also clear the routine from controller's routineById
      if (routineIdAfter == null || routineIdAfter == 0) {
        if (routineIdBefore != null) {
          HomeController.to.state.routineById.remove(routineIdBefore);
        }
      }
    }
  }

  Future<void> _ensureRoutineSelected(BuildContext context) async {
    final existing = Globals.sharedPreferences.getInt('selected_routine') ??
        Globals.sharedPreferences.getInt('selectedRoutineId') ??
        Globals.sharedPreferences.getInt('selected_routine_id');
    if ((existing ?? 0) <= 0) {
      await _openRoutineModal(context, allowWhenSelected: true);
    } else {
      await _loadSelectedRoutine();
    }
  }

  Future<void> _changeRoutine(BuildContext context) async {
    await _openRoutineModal(context, allowWhenSelected: true);
  }

  void _ensureInitialized(BuildContext context) {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);
    _loadUser();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await HomeController.to.refreshUserDayPrefs();

      // Reset day selection to current day when navigating to home screen
      HomeController.to.resetToCurrentDay();

      // Clear cache to force reload of routine details
      _lastLoadedRoutineId = null;
      _lastLoadTime = null;

      // Refresh subscription data!
      if (Get.isRegistered<SubscriptionController>()) {
        await Get.find<SubscriptionController>().loadPlans();
      }

      await _loadSelectedRoutine();
      // Weekly stats are fetched during controller initialization

      // Check routine expiry (only happens once per session)
      if (mounted) {
        await HomeController.to.checkRoutineExpiry(
          context,
          onExploreRoutines: () async {
            if (mounted) {
              await _openRoutineModal(context, allowWhenSelected: true);
            }
          },
        );
      }
    });

    // Set initialized flag immediately so dependency-refresh can run.
    _hasInitialized = true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.resumed) {
      _isPageVisible = true;
      // Skip any protected work when the user isn't logged in. This stale
      // HomePage instance can outlive a logout/login cycle (it's held by
      // _HomeScreenController.pages), so on resume we'd otherwise trigger
      // a 401 via fetchWeeklyStats and get bounced to /welcome.
      final bool isLoggedIn =
          Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
      if (!isLoggedIn) return;
      // Only refresh if page is active and initialized
      if (mounted && _hasInitialized) {
        Future.microtask(() async {
          if (mounted && _isPageVisible) {
            // Refresh subscription data!
            if (Get.isRegistered<SubscriptionController>() &&
                !ProductUiConfig.hideSubscriptionUi) {
              await Get.find<SubscriptionController>().loadPlans();
            }
            // Refresh progress data for today's routine
            final controller = Get.find<HomeController>();
            controller.resetToCurrentDay();
            await controller.syncUserProgramFromServer();
            final uid = controller.state.userId.value;
            if (uid.isNotEmpty) {
              await controller.fetchRoutinesForUser(uid, awaitRefresh: true);
            }
            _lastLoadedRoutineId = null;
            _lastLoadTime = null;
            await controller.refreshUserDayPrefs();
            await _loadSelectedRoutine();
            await _refreshRoutineScheduleFromApi();
            await controller.refreshOnHomeVisible(force: true);
          }
        });
      }
    } else if (state == AppLifecycleState.paused) {
      _isPageVisible = false;
    }
  }

  void _cleanup() {
    WidgetsBinding.instance.removeObserver(this);
    _isPageVisible = false;

    // Clean up all routine detail controllers with this routine
    if (_selectedRoutineId != null) {
      final tag = 'home-$_selectedRoutineId-';
      // Find and delete all controllers with this prefix
      for (int i = 1; i <= 7; i++) {
        final dayTag = '${tag}day $i';
        if (Get.isRegistered<RoutineDetailController>(tag: dayTag)) {
          Get.delete<RoutineDetailController>(tag: dayTag);
        }
      }
    }
  }

  void _maybeRefreshOnDependencies() {
    final now = DateTime.now();
    final shouldRefresh = _lastRefreshTime == null ||
        now.difference(_lastRefreshTime!) > const Duration(seconds: 2);

    if (mounted && _hasInitialized && shouldRefresh) {
      _lastRefreshTime = now;
      HomeController.to.resetToCurrentDay();
      Future.microtask(() async {
        if (!mounted) return;
        await Get.find<HomeController>().refreshOnHomeVisible(force: true);
      });
    }
  }

  // Cache to prevent redundant API calls
  int? _lastLoadedRoutineId;
  DateTime? _lastLoadTime;

  Future<void> _refreshRoutineScheduleFromApi() async {
    if ((_selectedRoutineId ?? 0) <= 0) {
      return;
    }
    if ((_userId ?? '').isEmpty) {
      return;
    }

    // Check if force reload flag is set (from routine edit)
    final forceReload =
        Globals.sharedPreferences.getBool('force_routine_reload') ?? false;
    if (forceReload) {
      await Globals.sharedPreferences.remove('force_routine_reload');
      _lastLoadedRoutineId = null;
      _lastLoadTime = null;
    }

    // Skip if already loaded recently (within 5 seconds to prevent rapid duplicate calls)
    if (_lastLoadedRoutineId == _selectedRoutineId &&
        _lastLoadTime != null &&
        DateTime.now().difference(_lastLoadTime!) <
            const Duration(seconds: 5)) {
      DateTime.now().difference(_lastLoadTime!);

      return;
    }

    if (_isLoadingRoutineSchedule) {
      return;
    }

    _isLoadingRoutineSchedule = true;
    try {
      // Source the routines list from GetX state instead of firing a
      // duplicate raw http.get against /yoga-routines/basic.
      //
      // Priority:
      //   1. HomeController.state.routines  — already loaded for this
      //      session (instant, zero I/O).
      //   2. RoutineService.getBasicRoutinesCached() — returns the cached
      //      copy from SharedPreferences instantly and refreshes in the
      //      background. Replaces the previous ~15s timeout window.
      final controller = Get.find<HomeController>();
      final selectedSnapshot =
          _readSelectedRoutineSnapshot(_selectedRoutineId ?? 0);

      List<Map<String, dynamic>> list = controller.state.routines.isNotEmpty
          ? List<Map<String, dynamic>>.from(controller.state.routines)
          : const <Map<String, dynamic>>[];

      if (list.isEmpty && selectedSnapshot == null) {
        list = await Get.find<RoutineService>().getBasicRoutinesCached(
          userId: _userId,
        );
      }

      if (list.isEmpty && selectedSnapshot == null) {
        await _setFallbackUserDayPrefs();
        return;
      }

      Map<String, dynamic>? matched = selectedSnapshot;
      for (final e in list) {
        if (matched != null) break;
        final dynamic raw = e['routine_yoga_id'] ?? e['id'] ?? e['routine_id'];
        final int? rid = raw is int ? raw : int.tryParse(raw?.toString() ?? '');
        if (rid == _selectedRoutineId) {
          matched = Map<String, dynamic>.from(e);
          break;
        }
      }

      // If routine not found, try to auto-select the first available routine
      if (matched == null) {
        debugPrint(
            '??  Routine $_selectedRoutineId not found. Available: ${list.length}');
        if (list.isNotEmpty) {
          final firstRoutine = list.first;
          final dynamic raw = firstRoutine['routine_yoga_id'] ??
              firstRoutine['id'] ??
              firstRoutine['routine_id'];
          final int? rid =
              raw is int ? raw : int.tryParse(raw?.toString() ?? '');

          if (rid != null && rid > 0) {
            debugPrint('?? Auto-selecting routine: $rid');
            matched = firstRoutine;
            _selectedRoutineId = rid;
            _selectedRoutineName = firstRoutine['routine_yoga_name'] ??
                firstRoutine['name'] ??
                firstRoutine['routine_name'] ??
                'Routine';

            // Update SharedPreferences with the new routine
            await Globals.sharedPreferences.setInt('selected_routine', rid);
            await Globals.sharedPreferences.setInt('selected_routine_id', rid);
            await Globals.sharedPreferences.setString(
                'selectedRoutineName', _selectedRoutineName ?? 'Routine');

            // Update UI immediately
            if (mounted) {
              setState(() {
                // State already updated above, just trigger rebuild
              });
            }
          }
        }

        if (matched == null) {
          await _setFallbackUserDayPrefs();
          return;
        }
      }

      final prefRaw = matched['day_preference'] ?? matched['dayPreference'];
      final listRaw = matched['days_list'] ?? matched['daysList'];
      final pref = (prefRaw is String) ? prefRaw.toLowerCase().trim() : null;
      final days = HomeScreenUtils.extractIsoWeekdayList(listRaw);
      final String? matchedName =
          HomeScreenUtils.extractFieldFromJson(matched, [
        'routine_yoga_name',
        'name',
        'routine_name',
        'routineName',
        'title',
      ]);
      final String? matchedLevel =
          HomeScreenUtils.extractFieldFromJson(matched, [
        'difficulty_level',
        'difficulty',
        'level',
        'routine_level',
      ]);

      final Map<String, dynamic> metaRaw = (matched['yoga_metadata'] as Map?)
              ?.map((k, v) => MapEntry('$k', v)) ??
          {};
      final userPrefs = await _readUserDayPrefs();
      final metaCount = HomeScreenUtils.countMetaDays(metaRaw);
      final mappingDays = HomeScreenUtils.scheduleWeekdaysForRoutine(
        matched,
        metaSlotCount: metaCount,
        userPrefs: userPrefs,
      );

      debugPrint(' HomeScreen _loadSelectedRoutine:');
      debugPrint('   Routine days_list: $days');
      debugPrint('   Metadata count: $metaCount');
      debugPrint('   User preferences: $userPrefs');
      debugPrint('   Final mapping: $mappingDays');
      debugPrint('   Day preference: $pref');

      if (!mounted) return;
      setState(() {
        // Keep header text in sync with selected routine even after timeout/reload paths.
        _selectedRoutineName = (matchedName != null && matchedName.isNotEmpty)
            ? matchedName
            : _selectedRoutineName;
        _selectedRoutineLevel =
            (matchedLevel != null && matchedLevel.isNotEmpty)
                ? matchedLevel
                : _selectedRoutineLevel;
        _dayPreference = pref;
        _selectedDaysList = mappingDays;
        // Update routine name if it was auto-selected
        // (will already be set from the auto-select logic above)
        debugPrint(
            '   ? setState completed: _dayPreference=$_dayPreference, _selectedDaysList=$_selectedDaysList, routineId=$_selectedRoutineId, routineName=$_selectedRoutineName');
      });

      // Update HomeController with the matched routine so day mappings
      // recompute with the latest yoga_metadata. Re-use the controller
      // ref we already grabbed at the top of this function.
      controller.state.routines.assignAll([matched]);
      controller.state.routineById[_selectedRoutineId!] = matched;
      debugPrint(
          '?? HomeScreen: Updated controller with routine data, calling _recomputeRoutinesByDay');
      await controller.refreshUserDayPrefs();
      controller.state.progressRefreshTrigger.value++;

      // Update cache
      _lastLoadedRoutineId = _selectedRoutineId;
      _lastLoadTime = DateTime.now();
    } catch (e) {
      if (mounted) {
        await _setFallbackUserDayPrefs();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingRoutineSchedule = false;
        });
      }
    }
  }

  Future<void> _setFallbackUserDayPrefs() async {
    final userPrefs = await _readUserDayPrefs();
    if (userPrefs.isNotEmpty && mounted) {
      setState(() {
        _dayPreference = 'selected';
        _selectedDaysList = userPrefs;
      });
    }
  }

  /// Resolves [yoga_metadata] key "day N" for [isoWeekday] (1=Mon..7=Sun).
  /// Returns null when this weekday is not part of the routine (e.g. 4-day plan → Fri–Sun).
  String? _routineMetadataDayKeyForIso(
    int isoWeekday,
    HomeController controller,
  ) {
    var days = _selectedDaysList;
    if (days.isEmpty && controller.selectedDaysList.isNotEmpty) {
      days = controller.selectedDaysList.toList();
    }
    if (days.isNotEmpty) {
      final idx = days.indexOf(isoWeekday);
      if (idx == -1) return null;
      return 'day ${idx + 1}';
    }
    final rid = _selectedRoutineId;
    if (rid == null || rid <= 0) return null;
    final routine = controller.getRoutineById(rid);
    if (routine == null) return null;
    return controller.dayKeyForWeekday(routine, isoWeekday);
  }

  String _weekdayShort(int iso) {
    const names = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    return names[iso] ?? '$iso';
  }

  void _openSharePreview(BuildContext context) {
    HomeSharePreviewOpener.open(
      context: context,
      userName: _userName ?? '',
    );
  }

  Future<void> _onRefresh() async {
    if (Get.isRegistered<SubscriptionController>()) {
      await Get.find<SubscriptionController>().loadPlans();
    }

    final homeController = Get.find<HomeController>();
    await homeController.syncUserProgramFromServer();
    await homeController.fetchWeeklyStats();

    final uid = homeController.state.userId.value;
    if (uid.isNotEmpty) {
      await homeController.fetchRoutinesForUser(uid, awaitRefresh: true);
    } else {
      await homeController.fetchRoutines(awaitRefresh: true);
    }

    _lastLoadedRoutineId = null;
    _lastLoadTime = null;

    await homeController.refreshUserDayPrefs();
    await _loadSelectedRoutine();
    await _refreshRoutineScheduleFromApi();

    if (mounted) {
      homeController.state.progressRefreshTrigger.value++;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<HomeController>()) {
      YogaBindings.registerServices();
      YogaBindings.registerControllers();
    }
    _ensureInitialized(context);
    _maybeRefreshOnDependencies();
    final controller = Get.find<HomeController>();

    final int todayIso = DateTime.now().weekday;

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        if (Get.isRegistered<HomeShellController>()) {
          await Get.find<HomeShellController>().handleShellSystemBack(context);
          return;
        }
        final shouldExit = await showExitConfirmationDialog(context);
        if (shouldExit == true) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: CustomAppBar(
          imagePath: 'assets/app_logo.png',
          showMenu: true,
          isHomePage: true,
          showBrandTitle: true,
          showHomeButton: false,
          onShare: () => _openSharePreview(context),
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: HomeScreenTheme.pageBackground(context)),
            RefreshIndicator(
              onRefresh: _onRefresh,
              color: AppColors.primaryColor,
              child: Obx(() {
                _refreshTick.value;
                final hasRoutine = (_selectedRoutineId ?? 0) > 0;
                return HomeDashboardContent(
                  userName: (_userName != null && _userName!.isNotEmpty)
                      ? _userName!
                      : 'Yogi',
                  loadingRoutine: _loadingPrefs,
                  hasRoutine: hasRoutine,
                  routineName: _selectedRoutineName,
                  routineLevel: _selectedRoutineLevel,
                  programLocked: OrgMembershipPrefs.lockMemberProgram,
                  onChangeRoutine: () => _changeRoutine(context),
                  onStartTodayYoga: () =>
                      _onStartTodayYoga(context, controller, todayIso),
                  onSelectRoutine: () => _changeRoutine(context),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onStartTodayYoga(
    BuildContext context,
    HomeController controller,
    int todayIso,
  ) async {
    controller.resetToCurrentDay();
    final hasRoutine = (_selectedRoutineId ?? 0) > 0;
    if (!hasRoutine) {
      if (!context.mounted) return;
      await _changeRoutine(context);
      return;
    }
    final mappedDayKey =
        _routineMetadataDayKeyForIso(todayIso, controller);
    if (mappedDayKey == null) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Today is a rest day in your schedule. Enjoy the break!'),
        ),
      );
      return;
    }
    await _openTodayRoutineDetail(context, controller, mappedDayKey);
  }

  Future<void> _openTodayRoutineDetail(
    BuildContext context,
    HomeController controller,
    String mappedDayKey,
  ) async {
    await HomeRoutineDetailOpener.open(
      context: context,
      controller: controller,
      mappedDayKey: mappedDayKey,
      selectedRoutineId: _selectedRoutineId,
      selectedRoutineName: _selectedRoutineName,
      userId: _userId,
      isLoadingRoutineSchedule: () => _isLoadingRoutineSchedule,
      refreshRoutineScheduleFromApi: _refreshRoutineScheduleFromApi,
    );
  }

  Widget _buildYogaSectionContent(
    BuildContext pageContext,
    HomeController controller,
    int todayIso,
  ) {
    final selectedId = controller.selectedDay.value;
    final hasRoutine = (_selectedRoutineId ?? 0) > 0;
    final String? mappedDayKey = (selectedId != 0 && hasRoutine)
        ? _routineMetadataDayKeyForIso(selectedId, controller)
        : null;
    final hasScheduledSession = mappedDayKey != null;
    final hasDay = selectedId != 0 && hasScheduledSession;
    final isCurrentDay = selectedId == todayIso;
    final isRestDay = hasRoutine &&
        selectedId != 0 &&
        !hasScheduledSession &&
        !_isLoadingRoutineSchedule;
    final isRoutineAvailable = SubscriptionController.hasSubscription;

    return YogaSectionContainer(
      hasDay: hasDay,
      hasRoutine: hasRoutine,
      isRestDay: isRestDay,
      isCurrentDay: isCurrentDay,
      isLoadingRoutineSchedule: _isLoadingRoutineSchedule,
      onOpenTodayRoutine: (mappedDayKey != null && isCurrentDay && isRoutineAvailable)
          ? () => _openTodayRoutineDetail(
                pageContext,
                controller,
                mappedDayKey,
              )
          : null,
      isRoutineAvailable: isRoutineAvailable,
    );
  }
}
